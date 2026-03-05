from typing import Optional
import logging
import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)

class WhatsAppService:
    def __init__(self):
        self.api_url = settings.WHATSAPP_API_URL
        self.phone_number_id = settings.WHATSAPP_PHONE_NUMBER_ID
        self.access_token = settings.WHATSAPP_ACCESS_TOKEN
        self._client: Optional[httpx.AsyncClient] = None

    @property
    def is_configured(self) -> bool:
        return bool(self.phone_number_id and self.access_token)

    def _get_client(self) -> httpx.AsyncClient:
        if self._client is None or self._client.is_closed:
            self._client = httpx.AsyncClient(timeout=10.0)
        return self._client

    async def close(self) -> None:
        if self._client and not self._client.is_closed:
            await self._client.aclose()

    async def send_message(
        self,
        to: str,
        message: str,
    ) -> bool:
        if not self.is_configured:
            logger.warning("WhatsApp not configured, skipping send")
            return False

        # Clean phone number (remove + and spaces)
        clean_number = to.replace("+", "").replace(" ", "").replace("-", "")

        url = f"{self.api_url}/{self.phone_number_id}/messages"
        headers = {
            "Authorization": f"Bearer {self.access_token}",
            "Content-Type": "application/json",
        }
        payload = {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": clean_number,
            "type": "text",
            "text": {
                "preview_url": True,
                "body": message,
            },
        }

        try:
            response = await self._get_client().post(url, json=payload, headers=headers)
            response.raise_for_status()
            data = response.json()
            logger.info(f"WhatsApp message sent: {data}")
            return True
        except httpx.HTTPStatusError as e:
            logger.error(f"WhatsApp API error: {e.response.text}")
            return False
        except Exception as e:
            logger.error(f"Failed to send WhatsApp message: {e}")
            return False

    async def send_template_message(
        self,
        to: str,
        template_name: str,
        language_code: str = "en",
        components: Optional[list] = None,
    ) -> bool:
        if not self.is_configured:
            return False

        clean_number = to.replace("+", "").replace(" ", "").replace("-", "")

        url = f"{self.api_url}/{self.phone_number_id}/messages"
        headers = {
            "Authorization": f"Bearer {self.access_token}",
            "Content-Type": "application/json",
        }
        payload = {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": clean_number,
            "type": "template",
            "template": {
                "name": template_name,
                "language": {"code": language_code},
            },
        }

        if components:
            payload["template"]["components"] = components

        try:
            response = await self._get_client().post(url, json=payload, headers=headers)
            response.raise_for_status()
            return True
        except Exception as e:
            logger.error(f"Failed to send WhatsApp template: {e}")
            return False

    async def send_location(
        self,
        to: str,
        latitude: float,
        longitude: float,
        name: str = "Emergency Location",
        address: str = "",
    ) -> bool:
        if not self.is_configured:
            return False

        clean_number = to.replace("+", "").replace(" ", "").replace("-", "")

        url = f"{self.api_url}/{self.phone_number_id}/messages"
        headers = {
            "Authorization": f"Bearer {self.access_token}",
            "Content-Type": "application/json",
        }
        payload = {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": clean_number,
            "type": "location",
            "location": {
                "latitude": latitude,
                "longitude": longitude,
                "name": name,
                "address": address,
            },
        }

        try:
            response = await self._get_client().post(url, json=payload, headers=headers)
            response.raise_for_status()
            return True
        except Exception as e:
            logger.error(f"Failed to send WhatsApp location: {e}")
            return False
