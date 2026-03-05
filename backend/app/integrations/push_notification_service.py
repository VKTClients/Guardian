from typing import Optional, List, Dict, Any
import logging
import firebase_admin
from firebase_admin import credentials, messaging

from app.core.config import settings

logger = logging.getLogger(__name__)

class PushNotificationService:
    def __init__(self):
        self._initialized = False
        self._initialize_firebase()

    def _initialize_firebase(self):
        if self._initialized:
            return

        try:
            if not firebase_admin._apps:
                cred = credentials.Certificate(settings.FIREBASE_CREDENTIALS_PATH)
                firebase_admin.initialize_app(cred)
            self._initialized = True
        except Exception as e:
            logger.warning(f"Firebase not initialized: {e}")

    async def send_to_token(
        self,
        token: str,
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
        priority: str = "high",
    ) -> bool:
        if not self._initialized:
            logger.warning("Firebase not initialized")
            return False

        try:
            message = messaging.Message(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=data or {},
                token=token,
                android=messaging.AndroidConfig(
                    priority=priority,
                    notification=messaging.AndroidNotification(
                        channel_id="panic_alerts" if priority == "high" else "general",
                        priority="max" if priority == "high" else "default",
                    ),
                ),
                apns=messaging.APNSConfig(
                    payload=messaging.APNSPayload(
                        aps=messaging.Aps(
                            alert=messaging.ApsAlert(
                                title=title,
                                body=body,
                            ),
                            sound="default",
                            badge=1,
                        ),
                    ),
                ),
            )

            response = messaging.send(message)
            logger.info(f"Push notification sent: {response}")
            return True
        except Exception as e:
            logger.error(f"Failed to send push notification: {e}")
            return False

    async def send_to_tokens(
        self,
        tokens: List[str],
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
    ) -> Dict[str, Any]:
        if not self._initialized or not tokens:
            return {"success": 0, "failure": len(tokens)}

        try:
            message = messaging.MulticastMessage(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=data or {},
                tokens=tokens,
            )

            response = messaging.send_multicast(message)
            logger.info(f"Multicast sent: {response.success_count} success, {response.failure_count} failure")
            
            return {
                "success": response.success_count,
                "failure": response.failure_count,
            }
        except Exception as e:
            logger.error(f"Failed to send multicast: {e}")
            return {"success": 0, "failure": len(tokens)}

    async def send_panic_alert(
        self,
        token: str,
        panic_id: str,
        latitude: float,
        longitude: float,
    ) -> bool:
        return await self.send_to_token(
            token=token,
            title="🚨 EMERGENCY ALERT",
            body="Your contact needs help! Tap to view location.",
            data={
                "type": "panic",
                "panic_id": panic_id,
                "latitude": str(latitude),
                "longitude": str(longitude),
            },
            priority="high",
        )

    async def send_geofence_alert(
        self,
        token: str,
        zone_name: str,
        is_entering: bool,
    ) -> bool:
        action = "entering" if is_entering else "leaving"
        return await self.send_to_token(
            token=token,
            title=f"⚠️ {'Entering' if is_entering else 'Leaving'} Risk Zone",
            body=f"You are {action} {zone_name}. Stay alert.",
            data={
                "type": "geofence",
                "zone_name": zone_name,
                "action": action,
            },
            priority="high",
        )

    async def send_safe_notification(
        self,
        token: str,
        contact_name: str,
    ) -> bool:
        return await self.send_to_token(
            token=token,
            title="✅ All Clear",
            body=f"{contact_name} has confirmed they are safe.",
            data={
                "type": "safe",
            },
            priority="default",
        )

    async def subscribe_to_topic(self, tokens: List[str], topic: str) -> bool:
        if not self._initialized:
            return False

        try:
            response = messaging.subscribe_to_topic(tokens, topic)
            logger.info(f"Subscribed to topic {topic}: {response.success_count} success")
            return True
        except Exception as e:
            logger.error(f"Failed to subscribe to topic: {e}")
            return False

    async def unsubscribe_from_topic(self, tokens: List[str], topic: str) -> bool:
        if not self._initialized:
            return False

        try:
            response = messaging.unsubscribe_from_topic(tokens, topic)
            logger.info(f"Unsubscribed from topic {topic}: {response.success_count} success")
            return True
        except Exception as e:
            logger.error(f"Failed to unsubscribe from topic: {e}")
            return False
