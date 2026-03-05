from typing import Optional
from pydantic import BaseModel, Field, field_validator
import phonenumbers

class OtpRequestSchema(BaseModel):
    phone_number: str = Field(..., min_length=9, max_length=20)
    country_code: str = Field(default="+27", min_length=2, max_length=5)

    @field_validator("phone_number")
    @classmethod
    def validate_phone(cls, v: str) -> str:
        # Remove any non-digit characters
        cleaned = "".join(filter(str.isdigit, v))
        if len(cleaned) < 9 or len(cleaned) > 15:
            raise ValueError("Invalid phone number length")
        return cleaned

    @field_validator("country_code")
    @classmethod
    def validate_country_code(cls, v: str) -> str:
        if not v.startswith("+"):
            v = f"+{v}"
        return v

class OtpVerifySchema(BaseModel):
    phone_number: str = Field(..., min_length=9, max_length=20)
    country_code: str = Field(default="+27")
    otp: str = Field(..., min_length=6, max_length=6)
    device_id: str = Field(..., min_length=1)
    device_name: Optional[str] = None
    platform: str = Field(..., pattern="^(android|ios)$")
    fcm_token: Optional[str] = None

    @field_validator("otp")
    @classmethod
    def validate_otp(cls, v: str) -> str:
        if not v.isdigit():
            raise ValueError("OTP must contain only digits")
        return v

class TokenResponseSchema(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: "UserResponseSchema"

class RefreshTokenSchema(BaseModel):
    refresh_token: str

class UserResponseSchema(BaseModel):
    id: str
    phone_number: str
    phone_country_code: str
    display_name: Optional[str] = None
    profile_image_url: Optional[str] = None
    is_verified: bool
    created_at: str

    class Config:
        from_attributes = True

# Update forward reference
TokenResponseSchema.model_rebuild()
