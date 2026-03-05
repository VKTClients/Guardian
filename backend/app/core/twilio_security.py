from fastapi import Request, HTTPException, status
from twilio.request_validator import RequestValidator

from app.core.config import settings


async def verify_twilio_signature(request: Request) -> None:
    """
    Dependency that validates the X-Twilio-Signature header on incoming
    Twilio webhook requests. Raises HTTP 403 if the signature is invalid.
    """
    if not settings.TWILIO_AUTH_TOKEN:
        return

    validator = RequestValidator(settings.TWILIO_AUTH_TOKEN)

    signature = request.headers.get("X-Twilio-Signature", "")
    url = str(request.url)

    # Twilio signs against the raw form body key=value pairs
    form_data = await request.form()
    params = dict(form_data)

    if not validator.validate(url, params, signature):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid Twilio webhook signature",
        )
