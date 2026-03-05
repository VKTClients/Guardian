from typing import Optional
import asyncio
import logging
from twilio.rest import Client
from twilio.base.exceptions import TwilioRestException

from app.core.config import settings

logger = logging.getLogger(__name__)

class SmsGateway:
    def __init__(self):
        self.client = None
        self.from_number = settings.TWILIO_PHONE_NUMBER
        
        if settings.TWILIO_ACCOUNT_SID and settings.TWILIO_AUTH_TOKEN:
            self.client = Client(
                settings.TWILIO_ACCOUNT_SID,
                settings.TWILIO_AUTH_TOKEN,
            )

    async def send_sms(
        self,
        to: str,
        message: str,
        from_number: Optional[str] = None,
    ) -> bool:
        if not self.client:
            logger.warning("SMS gateway not configured, skipping send")
            return False

        try:
            msg = await asyncio.to_thread(
                self.client.messages.create,
                body=message,
                from_=from_number or self.from_number,
                to=to,
            )
            logger.info(f"SMS sent successfully: {msg.sid}")
            return True
        except TwilioRestException as e:
            logger.error(f"Failed to send SMS: {e}")
            return False
        except Exception as e:
            logger.error(f"Unexpected error sending SMS: {e}")
            return False

    async def send_panic_sms(
        self,
        to: str,
        encrypted_payload: str,
    ) -> bool:
        message = f"{settings.SMS_GATEWAY_NUMBER}|{encrypted_payload}"
        return await self.send_sms(to=to, message=message)

    async def get_message_status(self, message_sid: str) -> Optional[str]:
        if not self.client:
            return None

        try:
            message = await asyncio.to_thread(self.client.messages(message_sid).fetch)
            return message.status
        except Exception as e:
            logger.error(f"Failed to get message status: {e}")
            return None


class AfricasTalkingGateway:
    def __init__(self):
        self.username = settings.AT_USERNAME
        self.api_key = settings.AT_API_KEY
        self.shortcode = settings.AT_SHORTCODE
        self.client = None

        if self.username and self.api_key:
            try:
                import africastalking
                africastalking.initialize(self.username, self.api_key)
                self.client = africastalking.SMS
            except ImportError:
                logger.warning("Africa's Talking SDK not installed")

    async def send_sms(
        self,
        to: str,
        message: str,
    ) -> bool:
        if not self.client:
            logger.warning("Africa's Talking not configured")
            return False

        try:
            response = await asyncio.to_thread(self.client.send, message, [to], self.shortcode)
            logger.info(f"AT SMS response: {response}")
            return True
        except Exception as e:
            logger.error(f"Failed to send SMS via AT: {e}")
            return False
