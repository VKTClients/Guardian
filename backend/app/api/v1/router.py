from fastapi import APIRouter

from app.api.v1.endpoints import auth, panic, contacts, zones, whatsapp, subscription, user

api_router = APIRouter()

api_router.include_router(auth.router, prefix="/auth", tags=["Authentication"])
api_router.include_router(panic.router, prefix="/panic", tags=["Panic"])
api_router.include_router(contacts.router, prefix="/contacts", tags=["Contacts"])
api_router.include_router(zones.router, prefix="/zones", tags=["Risk Zones"])
api_router.include_router(whatsapp.router, prefix="/whatsapp", tags=["WhatsApp"])
api_router.include_router(subscription.router, prefix="/subscription", tags=["Subscription"])
api_router.include_router(user.router, prefix="/user", tags=["User"])
