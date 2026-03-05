from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, Field, field_validator

class ContactCreateSchema(BaseModel):
    contact_name: str = Field(..., min_length=1, max_length=100)
    phone_number: str = Field(..., min_length=9, max_length=20)
    phone_country_code: str = Field(default="+27")
    relationship: Optional[str] = None
    notify_via_sms: bool = True
    notify_via_whatsapp: bool = True
    notify_via_call: bool = False
    priority: int = Field(default=1, ge=1, le=10)

    @field_validator("phone_number")
    @classmethod
    def validate_phone(cls, v: str) -> str:
        cleaned = "".join(filter(str.isdigit, v))
        if len(cleaned) < 9 or len(cleaned) > 15:
            raise ValueError("Invalid phone number length")
        return cleaned

class ContactUpdateSchema(BaseModel):
    contact_name: Optional[str] = Field(None, min_length=1, max_length=100)
    phone_number: Optional[str] = None
    phone_country_code: Optional[str] = None
    relationship: Optional[str] = None
    notify_via_sms: Optional[bool] = None
    notify_via_whatsapp: Optional[bool] = None
    notify_via_call: Optional[bool] = None
    priority: Optional[int] = Field(None, ge=1, le=10)
    is_active: Optional[bool] = None

class ContactResponseSchema(BaseModel):
    id: str
    contact_name: str
    phone_number: str
    phone_country_code: str
    relationship: Optional[str] = None
    notify_via_sms: bool
    notify_via_whatsapp: bool
    notify_via_call: bool
    priority: int
    is_active: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True

class ContactReorderSchema(BaseModel):
    contact_ids: List[str] = Field(..., min_length=1)
