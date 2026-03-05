# Project Guardian - System Architecture

## 1. High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           MOBILE APP (Flutter)                          │
├─────────────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐    │
│  │   Panic     │  │   Risk      │  │   Family    │  │   Auth      │    │
│  │   Module    │  │   Radar     │  │   Circle    │  │   Module    │    │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘    │
│         │                │                │                │            │
│  ┌──────┴────────────────┴────────────────┴────────────────┴──────┐    │
│  │                    SERVICE LAYER                                │    │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐           │    │
│  │  │ Location │ │   SMS    │ │  Offline │ │  Push    │           │    │
│  │  │ Service  │ │ Service  │ │  Cache   │ │ Handler  │           │    │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘           │    │
│  └─────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                    ┌───────────────┼───────────────┐
                    │               │               │
              ┌─────▼─────┐   ┌─────▼─────┐   ┌─────▼─────┐
              │  Silent   │   │   HTTPS   │   │   Push    │
              │    SMS    │   │    API    │   │   (FCM)   │
              └─────┬─────┘   └─────┬─────┘   └─────┬─────┘
                    │               │               │
┌───────────────────┼───────────────┼───────────────┼─────────────────────┐
│                   │         BACKEND (FastAPI)     │                     │
│  ┌────────────────▼───────────────▼───────────────▼────────────────┐   │
│  │                         API GATEWAY                              │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐            │   │
│  │  │  Auth    │ │  Panic   │ │  Zones   │ │ Contacts │            │   │
│  │  │  Routes  │ │  Routes  │ │  Routes  │ │  Routes  │            │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘            │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                    │                                    │
│  ┌─────────────────────────────────▼───────────────────────────────┐   │
│  │                      SERVICE LAYER                               │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐            │   │
│  │  │   SMS    │ │ WhatsApp │ │   FCM    │ │ Geofence │            │   │
│  │  │ Gateway  │ │   API    │ │ Service  │ │ Service  │            │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘            │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                    │                                    │
│  ┌─────────────────────────────────▼───────────────────────────────┐   │
│  │                      DATA LAYER                                  │   │
│  │  ┌──────────────────┐  ┌──────────────────┐  ┌────────────────┐ │   │
│  │  │   PostgreSQL     │  │      Redis       │  │   S3/MinIO     │ │   │
│  │  │   (Primary DB)   │  │   (Cache/Queue)  │  │   (Assets)     │ │   │
│  │  └──────────────────┘  └──────────────────┘  └────────────────┘ │   │
│  └─────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────┘
```

## 2. Panic Button Reliability Architecture

### Critical Path (Zero Data Required)

```
┌──────────────────────────────────────────────────────────────────┐
│                    PANIC ACTIVATION FLOW                          │
├──────────────────────────────────────────────────────────────────┤
│                                                                   │
│  User Tap → GPS Lock → Encrypt Payload → Send via SMS            │
│                                                                   │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐       │
│  │  Panic  │───▶│  Get    │───▶│ Encrypt │───▶│  Send   │       │
│  │  Button │    │  GPS    │    │ Coords  │    │  SMS    │       │
│  └─────────┘    └─────────┘    └─────────┘    └─────────┘       │
│       │              │              │              │              │
│       │         ┌────▼────┐    ┌────▼────┐    ┌────▼────┐       │
│       │         │ Cached  │    │  AES    │    │ Silent  │       │
│       │         │ Last    │    │  256    │    │  SMS    │       │
│       │         │ Known   │    │  GCM    │    │ Gateway │       │
│       │         └─────────┘    └─────────┘    └─────────┘       │
│       │                                            │              │
│       │              FAILOVER CHAIN                │              │
│       │         ┌──────────────────────────────────┘              │
│       │         │                                                 │
│       │    ┌────▼────┐    ┌─────────┐    ┌─────────┐            │
│       │    │ Retry   │───▶│ Queue   │───▶│ Sync on │            │
│       │    │ 3x SMS  │    │ Offline │    │ Connect │            │
│       │    └─────────┘    └─────────┘    └─────────┘            │
│       │                                                          │
│       └──────────────────────────────────────────────────────────│
│                    CONFIRMATION FLOW                              │
│       ┌─────────┐    ┌─────────┐    ┌─────────┐                 │
│       │ Haptic  │───▶│ Visual  │───▶│  Audio  │                 │
│       │ Confirm │    │ Confirm │    │ Confirm │                 │
│       └─────────┘    └─────────┘    └─────────┘                 │
└──────────────────────────────────────────────────────────────────┘
```

### SMS Payload Format (Encrypted)

```
GUARDIAN|v1|{base64_encrypted_payload}

Decrypted payload:
{
  "uid": "user_uuid",
  "lat": -26.2041,
  "lng": 28.0473,
  "acc": 5.2,           // accuracy in meters
  "ts": 1708084800,     // unix timestamp
  "bat": 45,            // battery %
  "sig": "hmac_sha256"  // integrity check
}
```

## 3. Offline-First Data Strategy

```
┌─────────────────────────────────────────────────────────────────┐
│                    OFFLINE DATA LAYERS                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  LAYER 1: Critical (Always Available)                           │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ • Emergency contacts (encrypted)                           │ │
│  │ • User profile & auth tokens                               │ │
│  │ • Last known GPS coordinates                               │ │
│  │ • Panic queue (pending alerts)                             │ │
│  │ • SMS gateway number                                       │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  LAYER 2: Cached (Refreshed when online)                        │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ • Risk zone polygons (GeoJSON)                             │ │
│  │ • Map tiles (~50MB cap)                                    │ │
│  │ • Emergency resources/guides                               │ │
│  │ • Geofence boundaries                                      │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  LAYER 3: Sync Queue (Upload when connected)                    │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ • Incident reports                                         │ │
│  │ • Location history                                         │ │
│  │ • Analytics events                                         │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 4. Low-RAM Performance Strategy

### Memory Budget (2GB Device Target)

| Component | Max Memory | Strategy |
|-----------|-----------|----------|
| Map Tiles | 50MB | LRU cache, aggressive eviction |
| UI Widgets | 30MB | Lazy loading, widget recycling |
| Location Buffer | 5MB | Circular buffer, 100 points max |
| Risk Zones | 10MB | Simplified polygons, LOD |
| Images | 20MB | Compressed, lazy decode |
| **Total App** | **~120MB** | Hard limit enforcement |

### Optimization Techniques

1. **Snapshot-First Map**: Show static image, load interactive on demand
2. **Widget Pooling**: Reuse list item widgets
3. **Isolate Processing**: Heavy work off main thread
4. **Aggressive GC**: Manual hints after large operations
5. **Hardware Layers**: Force GPU rendering for animations

## 5. Battery Optimization

```
┌─────────────────────────────────────────────────────────────────┐
│                    BATTERY MODES                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  DRIVING MODE (Active)                                          │
│  ├── GPS: High accuracy, 5s interval                            │
│  ├── Map: Full interactive                                      │
│  ├── Screen: Always on                                          │
│  └── Est. drain: ~15%/hour                                      │
│                                                                  │
│  COMMUTING MODE (Passive)                                       │
│  ├── GPS: Balanced, 30s interval                                │
│  ├── Map: Hidden/minimal                                        │
│  ├── Screen: Off (audio alerts)                                 │
│  └── Est. drain: ~3%/hour                                       │
│                                                                  │
│  BACKGROUND MODE (Monitoring)                                   │
│  ├── GPS: Significant location changes only                     │
│  ├── Map: None                                                  │
│  ├── Geofence: System-managed                                   │
│  └── Est. drain: ~0.5%/hour                                     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 6. Security Architecture

### Encryption Layers

```
┌─────────────────────────────────────────────────────────────────┐
│  TRANSPORT        │  TLS 1.3 (API), SMS encryption              │
├───────────────────┼─────────────────────────────────────────────┤
│  PAYLOAD          │  AES-256-GCM for panic data                 │
├───────────────────┼─────────────────────────────────────────────┤
│  STORAGE          │  Hive encrypted box (local)                 │
├───────────────────┼─────────────────────────────────────────────┤
│  AUTH             │  JWT + refresh tokens, device binding       │
└───────────────────┴─────────────────────────────────────────────┘
```

### Key Management

- **Device Key**: Generated on first launch, stored in secure enclave
- **Session Key**: Derived from device key + server challenge
- **Panic Key**: Pre-shared with backend, rotated monthly

## 7. API Design

### Core Endpoints

```
POST   /api/v1/auth/otp/request     # Request SMS OTP
POST   /api/v1/auth/otp/verify      # Verify OTP, get tokens
POST   /api/v1/auth/refresh         # Refresh access token

POST   /api/v1/panic/trigger        # HTTP panic (when online)
POST   /api/v1/panic/sms-inbound    # SMS gateway webhook
GET    /api/v1/panic/status/{id}    # Check panic status

GET    /api/v1/zones/risk           # Get risk zone GeoJSON
POST   /api/v1/zones/report         # Report incident
GET    /api/v1/zones/heatmap        # Get heatmap data

GET    /api/v1/contacts             # List emergency contacts
POST   /api/v1/contacts             # Add contact
DELETE /api/v1/contacts/{id}        # Remove contact

POST   /api/v1/whatsapp/blast       # Trigger WhatsApp alert
GET    /api/v1/whatsapp/status      # Check delivery status

GET    /api/v1/subscription/status  # Check subscription
POST   /api/v1/subscription/create  # Create subscription
```

## 8. Database Schema Overview

See `docs/DATABASE_SCHEMA.md` for full schema.

### Core Tables

- `users` - User accounts
- `devices` - Registered devices
- `emergency_contacts` - Trusted contacts
- `panic_events` - Panic history
- `risk_zones` - Danger zone polygons
- `incident_reports` - User reports
- `subscriptions` - Payment/entitlements
- `geofences` - User geofence configs
