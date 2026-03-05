from typing import Optional, List
from datetime import datetime, timezone
from uuid import UUID
import base64
import hashlib
import hmac
import json
import logging
import time

from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_

from app.core.config import settings
from app.models.panic_event import PanicEvent, PanicNotification, PanicStatus, PanicTriggerType
from app.models.emergency_contact import EmergencyContact
from app.models.user import User
from app.integrations.sms_gateway import SmsGateway
from app.integrations.whatsapp_service import WhatsAppService
from app.integrations.push_notification_service import PushNotificationService

logger = logging.getLogger(__name__)

_SMS_PREFIX = "GUARDIAN|v1|"
_SMS_PAYLOAD_MAX_AGE_SECONDS = 300  # reject replays older than 5 minutes

class PanicService:
    def __init__(self, db: AsyncSession):
        self.db = db
        self.sms_gateway = SmsGateway()
        self.whatsapp_service = WhatsAppService()
        self.push_service = PushNotificationService()

    async def trigger_panic(
        self,
        user_id: str,
        latitude: float,
        longitude: float,
        accuracy_meters: Optional[float] = None,
        altitude_meters: Optional[float] = None,
        battery_level: Optional[int] = None,
        network_type: Optional[str] = None,
        trigger_type: PanicTriggerType = PanicTriggerType.MANUAL,
        device_id: Optional[str] = None,
    ) -> PanicEvent:
        # Create panic event
        panic_event = PanicEvent(
            user_id=UUID(user_id),
            device_id=UUID(device_id) if device_id else None,
            latitude=latitude,
            longitude=longitude,
            accuracy_meters=accuracy_meters,
            altitude_meters=altitude_meters,
            battery_level=battery_level,
            network_type=network_type,
            trigger_type=trigger_type,
            status=PanicStatus.TRIGGERED,
            location_timestamp=datetime.utcnow(),
        )
        self.db.add(panic_event)
        await self.db.flush()

        # Get emergency contacts
        contacts = await self._get_active_contacts(user_id)

        # Send notifications to all contacts
        await self._notify_contacts(panic_event, contacts, latitude, longitude)

        # Update status
        panic_event.status = PanicStatus.CONTACTS_NOTIFIED
        await self.db.flush()

        return panic_event

    async def process_sms_panic(
        self,
        from_number: str,
        message_body: str,
    ) -> Optional[PanicEvent]:
        # Expected format: GUARDIAN|v1|{base64_encrypted_payload}
        if not message_body.startswith(_SMS_PREFIX):
            logger.debug("Ignoring non-Guardian SMS from %s", from_number)
            return None

        b64_payload = message_body[len(_SMS_PREFIX):].strip()

        try:
            raw = base64.b64decode(b64_payload)
        except Exception:
            logger.warning("SMS panic: invalid base64 from %s", from_number)
            return None

        if not settings.PANIC_ENCRYPTION_KEY:
            logger.error("PANIC_ENCRYPTION_KEY not configured — cannot decrypt SMS panic")
            return None

        # Key must be exactly 32 bytes for AES-256
        key = settings.PANIC_ENCRYPTION_KEY.encode()[:32].ljust(32, b"\x00")

        # Layout: 12-byte nonce || ciphertext+tag (AESGCM appends 16-byte tag)
        if len(raw) < 12 + 16:
            logger.warning("SMS panic: payload too short from %s", from_number)
            return None

        nonce = raw[:12]
        ciphertext = raw[12:]

        try:
            aesgcm = AESGCM(key)
            plaintext = aesgcm.decrypt(nonce, ciphertext, None)
        except Exception:
            logger.warning("SMS panic: decryption failed from %s", from_number)
            return None

        try:
            data = json.loads(plaintext.decode())
        except Exception:
            logger.warning("SMS panic: invalid JSON payload from %s", from_number)
            return None

        # Validate required fields
        required = {"uid", "lat", "lng", "ts", "sig"}
        if not required.issubset(data.keys()):
            logger.warning("SMS panic: missing fields in payload from %s", from_number)
            return None

        # Reject stale payloads (replay protection)
        payload_age = time.time() - data["ts"]
        if abs(payload_age) > _SMS_PAYLOAD_MAX_AGE_SECONDS:
            logger.warning(
                "SMS panic: stale payload (age=%.0fs) from %s", payload_age, from_number
            )
            return None

        # Verify HMAC-SHA256 integrity signature
        # Signature covers uid|lat|lng|ts
        expected_sig = hmac.new(
            key,
            f"{data['uid']}|{data['lat']}|{data['lng']}|{data['ts']}".encode(),
            hashlib.sha256,
        ).hexdigest()
        if not hmac.compare_digest(expected_sig, data["sig"]):
            logger.warning("SMS panic: HMAC verification failed from %s", from_number)
            return None

        # Look up user
        result = await self.db.execute(
            select(User).where(User.id == UUID(data["uid"]))
        )
        user = result.scalar_one_or_none()
        if user is None or not user.is_active:
            logger.warning("SMS panic: unknown or inactive user %s", data["uid"])
            return None

        # Trigger panic event
        panic_event = await self.trigger_panic(
            user_id=data["uid"],
            latitude=float(data["lat"]),
            longitude=float(data["lng"]),
            accuracy_meters=data.get("acc"),
            battery_level=data.get("bat"),
            network_type="none",
            trigger_type=PanicTriggerType.MANUAL,
        )
        return panic_event

    async def resolve_panic(
        self,
        panic_id: str,
        user_id: str,
        notes: Optional[str] = None,
    ) -> Optional[PanicEvent]:
        result = await self.db.execute(
            select(PanicEvent).where(
                PanicEvent.id == UUID(panic_id),
                PanicEvent.user_id == UUID(user_id),
            )
        )
        panic_event = result.scalar_one_or_none()

        if panic_event:
            panic_event.status = PanicStatus.RESOLVED
            panic_event.resolved_at = datetime.utcnow()
            panic_event.resolution_notes = notes
            panic_event.resolved_by = UUID(user_id)
            await self.db.flush()

            # Notify contacts that user is safe
            contacts = await self._get_active_contacts(user_id)
            await self._notify_safe(panic_event, contacts)

        return panic_event

    async def get_active_panic(self, user_id: str) -> Optional[PanicEvent]:
        result = await self.db.execute(
            select(PanicEvent).where(
                PanicEvent.user_id == UUID(user_id),
                PanicEvent.status.notin_([PanicStatus.RESOLVED, PanicStatus.FALSE_ALARM]),
            ).order_by(PanicEvent.triggered_at.desc())
        )
        return result.scalar_one_or_none()

    async def get_panic_history(
        self,
        user_id: str,
        limit: int = 20,
    ) -> List[PanicEvent]:
        result = await self.db.execute(
            select(PanicEvent)
            .where(PanicEvent.user_id == UUID(user_id))
            .order_by(PanicEvent.triggered_at.desc())
            .limit(limit)
        )
        return list(result.scalars().all())

    async def get_panic_status(self, panic_id: str, user_id: str) -> Optional[dict]:
        result = await self.db.execute(
            select(PanicEvent).where(
                and_(
                    PanicEvent.id == UUID(panic_id),
                    PanicEvent.user_id == UUID(user_id),
                )
            )
        )
        panic_event = result.scalar_one_or_none()

        if not panic_event:
            return None

        # Get notification stats
        notif_result = await self.db.execute(
            select(PanicNotification).where(
                PanicNotification.panic_event_id == UUID(panic_id)
            )
        )
        notifications = list(notif_result.scalars().all())

        total_contacts = len(notifications)
        contacts_notified = len([n for n in notifications if n.status in ["sent", "delivered"]])
        sms_delivered = any(n.channel == "sms" and n.status == "delivered" for n in notifications)
        whatsapp_delivered = any(n.channel == "whatsapp" and n.status == "delivered" for n in notifications)

        return {
            "id": str(panic_event.id),
            "status": panic_event.status.value,
            "contacts_notified": contacts_notified,
            "total_contacts": total_contacts,
            "sms_delivered": sms_delivered,
            "whatsapp_delivered": whatsapp_delivered,
            "last_update": datetime.utcnow(),
        }

    async def get_notifications_for_event(self, panic_id: str) -> List[PanicNotification]:
        result = await self.db.execute(
            select(PanicNotification).where(
                PanicNotification.panic_event_id == UUID(panic_id)
            ).order_by(PanicNotification.channel)
        )
        return list(result.scalars().all())

    async def _get_active_contacts(self, user_id: str) -> List[EmergencyContact]:
        result = await self.db.execute(
            select(EmergencyContact)
            .where(
                EmergencyContact.user_id == UUID(user_id),
                EmergencyContact.is_active == True,
            )
            .order_by(EmergencyContact.priority)
        )
        return list(result.scalars().all())

    async def _notify_contacts(
        self,
        panic_event: PanicEvent,
        contacts: List[EmergencyContact],
        latitude: float,
        longitude: float,
    ) -> None:
        location_url = f"https://maps.google.com/?q={latitude},{longitude}"
        message = (
            f"🚨 EMERGENCY ALERT 🚨\n\n"
            f"Your contact needs help!\n\n"
            f"📍 Location: {location_url}\n"
            f"🕐 Time: {datetime.utcnow().strftime('%Y-%m-%d %H:%M UTC')}\n\n"
            f"Please check on them immediately."
        )

        for contact in contacts:
            # Try WhatsApp first
            if contact.notify_via_whatsapp:
                notification = PanicNotification(
                    panic_event_id=panic_event.id,
                    contact_id=contact.id,
                    channel="whatsapp",
                    recipient_phone=contact.full_phone_number,
                    status="pending",
                )
                self.db.add(notification)

                try:
                    success = await self.whatsapp_service.send_message(
                        to=contact.full_phone_number,
                        message=message,
                    )
                    notification.status = "sent" if success else "failed"
                    notification.sent_at = datetime.utcnow()
                except Exception as e:
                    notification.status = "failed"
                    notification.failure_reason = str(e)

            # SMS fallback or primary
            if contact.notify_via_sms:
                notification = PanicNotification(
                    panic_event_id=panic_event.id,
                    contact_id=contact.id,
                    channel="sms",
                    recipient_phone=contact.full_phone_number,
                    status="pending",
                )
                self.db.add(notification)

                try:
                    success = await self.sms_gateway.send_sms(
                        to=contact.full_phone_number,
                        message=message,
                    )
                    notification.status = "sent" if success else "failed"
                    notification.sent_at = datetime.utcnow()
                except Exception as e:
                    notification.status = "failed"
                    notification.failure_reason = str(e)

        await self.db.flush()

    async def _notify_safe(
        self,
        panic_event: PanicEvent,
        contacts: List[EmergencyContact],
    ) -> None:
        message = (
            f"✅ ALL CLEAR\n\n"
            f"Your contact has confirmed they are safe.\n"
            f"The emergency alert has been resolved."
        )

        for contact in contacts:
            if contact.notify_via_sms:
                await self.sms_gateway.send_sms(
                    to=contact.full_phone_number,
                    message=message,
                )
