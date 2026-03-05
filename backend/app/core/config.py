from typing import List
from pydantic_settings import BaseSettings
from pydantic import AnyHttpUrl, model_validator
import json

_INSECURE_DEFAULTS = {"change-me-in-production", "your-secret-key-here-change-in-production", ""}

class Settings(BaseSettings):
    # Application
    APP_NAME: str = "Guardian"
    APP_ENV: str = "development"
    DEBUG: bool = True
    SECRET_KEY: str = "change-me-in-production"
    API_V1_PREFIX: str = "/api/v1"

    # Database
    DATABASE_URL: str = "postgresql+asyncpg://guardian:password@localhost:5432/guardian"
    DATABASE_POOL_SIZE: int = 20
    DATABASE_MAX_OVERFLOW: int = 10

    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"

    # JWT
    JWT_SECRET_KEY: str = "change-me-in-production"
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30

    # SMS Gateway (Twilio)
    TWILIO_ACCOUNT_SID: str = ""
    TWILIO_AUTH_TOKEN: str = ""
    TWILIO_PHONE_NUMBER: str = ""
    SMS_GATEWAY_NUMBER: str = ""

    # SMS Gateway (Africa's Talking)
    AT_USERNAME: str = ""
    AT_API_KEY: str = ""
    AT_SHORTCODE: str = ""

    # WhatsApp Business API
    WHATSAPP_API_URL: str = "https://graph.facebook.com/v18.0"
    WHATSAPP_PHONE_NUMBER_ID: str = ""
    WHATSAPP_ACCESS_TOKEN: str = ""

    # Firebase
    FIREBASE_CREDENTIALS_PATH: str = "./firebase-credentials.json"

    # Encryption
    PANIC_ENCRYPTION_KEY: str = ""

    # Sentry
    SENTRY_DSN: str = ""

    # CORS
    CORS_ORIGINS: List[str] = ["http://localhost:3000", "http://localhost:8080"]

    # Rate Limiting
    RATE_LIMIT_PER_MINUTE: int = 60
    OTP_RATE_LIMIT_PER_HOUR: int = 5

    @model_validator(mode="after")
    def validate_secrets(self) -> "Settings":
        if not self.DEBUG:
            if self.SECRET_KEY in _INSECURE_DEFAULTS:
                raise ValueError(
                    "SECRET_KEY must be set to a secure random value in production. "
                    "Generate one with: python -c \"import secrets; print(secrets.token_urlsafe(48))\""
                )
            if self.JWT_SECRET_KEY in _INSECURE_DEFAULTS:
                raise ValueError(
                    "JWT_SECRET_KEY must be set to a secure random value in production. "
                    "Generate one with: python -c \"import secrets; print(secrets.token_urlsafe(48))\""
                )
            if not self.PANIC_ENCRYPTION_KEY:
                raise ValueError(
                    "PANIC_ENCRYPTION_KEY must be set in production (32-byte AES key)."
                )
        return self

    class Config:
        env_file = ".env"
        case_sensitive = True

        @classmethod
        def parse_env_var(cls, field_name: str, raw_val: str):
            if field_name == "CORS_ORIGINS":
                return json.loads(raw_val)
            return raw_val

settings = Settings()
