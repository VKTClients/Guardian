# Project Guardian - UI State Flows

## 1. App State Machine

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         APP STATE MACHINE                                │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌──────────┐     ┌──────────┐     ┌──────────┐     ┌──────────┐       │
│  │  SPLASH  │────▶│  AUTH    │────▶│  ONBOARD │────▶│   HOME   │       │
│  └──────────┘     └──────────┘     └──────────┘     └──────────┘       │
│       │                │                                   │            │
│       │           ┌────▼────┐                              │            │
│       │           │  OTP    │                              │            │
│       │           │ VERIFY  │                              │            │
│       │           └─────────┘                              │            │
│       │                                                    │            │
│       └────────────────────────────────────────────────────┘            │
│                        (if authenticated)                               │
│                                                                          │
│  HOME STATE BRANCHES:                                                   │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐               │
│  │  NORMAL  │  │ DRIVING  │  │COMMUTING │  │  PANIC   │               │
│  │   MODE   │  │   MODE   │  │   MODE   │  │  ACTIVE  │               │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘               │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 2. Authentication Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         AUTH FLOW                                        │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌─────────────┐                                                        │
│  │ Phone Input │                                                        │
│  │   Screen    │                                                        │
│  └──────┬──────┘                                                        │
│         │                                                                │
│         ▼                                                                │
│  ┌─────────────┐     ┌─────────────┐                                   │
│  │  Validate   │────▶│  Request    │                                   │
│  │   Number    │     │    OTP      │                                   │
│  └─────────────┘     └──────┬──────┘                                   │
│                             │                                           │
│         ┌───────────────────┼───────────────────┐                      │
│         │                   │                   │                      │
│         ▼                   ▼                   ▼                      │
│  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐              │
│  │   Loading   │     │  OTP Input  │     │   Error     │              │
│  │   State     │     │   Screen    │     │   State     │              │
│  └─────────────┘     └──────┬──────┘     └─────────────┘              │
│                             │                                           │
│                             ▼                                           │
│                      ┌─────────────┐                                   │
│                      │  Verify OTP │                                   │
│                      └──────┬──────┘                                   │
│                             │                                           │
│         ┌───────────────────┼───────────────────┐                      │
│         │                   │                   │                      │
│         ▼                   ▼                   ▼                      │
│  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐              │
│  │   Success   │     │   Retry     │     │   Blocked   │              │
│  │  (New User) │     │   (Wrong)   │     │ (Too Many)  │              │
│  └──────┬──────┘     └─────────────┘     └─────────────┘              │
│         │                                                               │
│         ▼                                                               │
│  ┌─────────────┐                                                       │
│  │  Onboarding │                                                       │
│  │    Flow     │                                                       │
│  └─────────────┘                                                       │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 3. Panic Button Flow (CRITICAL)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    PANIC ACTIVATION FLOW                                 │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌─────────────┐                                                        │
│  │   IDLE      │  Large red button, always visible                     │
│  │   STATE     │  Pulsing animation (subtle)                           │
│  └──────┬──────┘                                                        │
│         │                                                                │
│         │ TAP                                                           │
│         ▼                                                                │
│  ┌─────────────┐                                                        │
│  │  COUNTDOWN  │  3-second countdown (configurable)                    │
│  │   STATE     │  "Slide to cancel" option                             │
│  │             │  Haptic pulses each second                            │
│  └──────┬──────┘                                                        │
│         │                                                                │
│    ┌────┴────┐                                                          │
│    │         │                                                          │
│    ▼         ▼                                                          │
│ CANCEL    CONFIRM                                                       │
│    │         │                                                          │
│    ▼         ▼                                                          │
│  ┌─────┐  ┌─────────────┐                                              │
│  │IDLE │  │  ACTIVATING │  Full-screen red                             │
│  └─────┘  │   STATE     │  GPS acquisition indicator                   │
│           └──────┬──────┘                                               │
│                  │                                                       │
│                  ▼                                                       │
│           ┌─────────────┐                                               │
│           │   SENDING   │  "Sending alert..."                          │
│           │   STATE     │  Progress indicator                          │
│           └──────┬──────┘                                               │
│                  │                                                       │
│      ┌───────────┼───────────┐                                         │
│      │           │           │                                         │
│      ▼           ▼           ▼                                         │
│  ┌───────┐  ┌─────────┐  ┌─────────┐                                  │
│  │ SENT  │  │ QUEUED  │  │ RETRY   │                                  │
│  │SUCCESS│  │(offline)│  │ STATE   │                                  │
│  └───┬───┘  └────┬────┘  └────┬────┘                                  │
│      │           │            │                                        │
│      └───────────┴────────────┘                                        │
│                  │                                                       │
│                  ▼                                                       │
│           ┌─────────────┐                                               │
│           │   ACTIVE    │  Panic mode active                           │
│           │   STATE     │  Location sharing enabled                    │
│           │             │  "I'm Safe" button visible                   │
│           └──────┬──────┘                                               │
│                  │                                                       │
│                  │ "I'm Safe" tap                                       │
│                  ▼                                                       │
│           ┌─────────────┐                                               │
│           │  RESOLVING  │  Confirmation dialog                         │
│           │   STATE     │  Optional: require PIN                       │
│           └──────┬──────┘                                               │
│                  │                                                       │
│                  ▼                                                       │
│           ┌─────────────┐                                               │
│           │  RESOLVED   │  "Alert cancelled"                           │
│           │   STATE     │  Return to IDLE                              │
│           └─────────────┘                                               │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 4. Panic UI States

### IDLE State
```
┌────────────────────────────┐
│  ≡  Guardian        🔔  👤 │
├────────────────────────────┤
│                            │
│     [Map Preview]          │
│                            │
│                            │
├────────────────────────────┤
│                            │
│      ┌──────────────┐      │
│      │              │      │
│      │    PANIC     │      │  ← Large, red, always visible
│      │              │      │
│      └──────────────┘      │
│                            │
│   🚗 Driving   🚶 Commute  │
├────────────────────────────┤
│  🏠    📍    🛡️    👥    ⚙️  │
└────────────────────────────┘
```

### COUNTDOWN State
```
┌────────────────────────────┐
│                            │
│                            │
│         ┌────────┐         │
│         │   3    │         │  ← Large countdown
│         └────────┘         │
│                            │
│    Sending alert in...     │
│                            │
│   ════════════════════     │  ← Slide to cancel
│   ◀── Slide to cancel      │
│                            │
│                            │
└────────────────────────────┘
```

### ACTIVE State
```
┌────────────────────────────┐
│  🔴 PANIC ACTIVE           │  ← Red header
├────────────────────────────┤
│                            │
│  ✓ Alert sent to 3 contacts│
│  ✓ Location sharing active │
│  ✓ SMS delivered           │
│                            │
│     [Live Map View]        │
│     📍 Your location       │
│                            │
├────────────────────────────┤
│                            │
│      ┌──────────────┐      │
│      │   I'M SAFE   │      │  ← Green button
│      └──────────────┘      │
│                            │
│   Last update: 10s ago     │
└────────────────────────────┘
```

## 5. Mode Toggle States

### Driving Mode
```
┌────────────────────────────┐
│  🚗 DRIVING MODE      ✕    │
├────────────────────────────┤
│                            │
│     [Full Interactive      │
│          Map]              │
│                            │
│     Navigation focus       │
│     Speed indicator        │
│                            │
├────────────────────────────┤
│      ┌──────────────┐      │
│      │    PANIC     │      │
│      └──────────────┘      │
│                            │
│  ⚠️ Entering risk zone     │  ← Geofence alert
└────────────────────────────┘
```

### Commuting Mode
```
┌────────────────────────────┐
│                            │
│                            │
│                            │
│      ┌──────────────┐      │
│      │              │      │
│      │    PANIC     │      │  ← Only panic button
│      │              │      │
│      └──────────────┘      │
│                            │
│       🔊 Audio alerts ON   │
│                            │
│      [Tap for full UI]     │
│                            │
└────────────────────────────┘
Background: Pure black (OLED battery save)
```

## 6. Risk Radar States

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         RISK RADAR STATES                                │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  LOADING STATE                                                          │
│  ┌────────────────────────────┐                                        │
│  │  [Static Map Snapshot]     │  ← Snapshot-first approach             │
│  │                            │                                        │
│  │     Loading zones...       │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
│  INTERACTIVE STATE                                                      │
│  ┌────────────────────────────┐                                        │
│  │  [MapLibre GL Map]         │                                        │
│  │                            │                                        │
│  │  🔴 High risk              │  ← Heatmap overlay                     │
│  │  🟡 Medium risk            │                                        │
│  │  🟢 Low risk               │                                        │
│  │                            │                                        │
│  │  📍 User reports           │  ← Incident pins                       │
│  └────────────────────────────┘                                        │
│                                                                          │
│  OFFLINE STATE                                                          │
│  ┌────────────────────────────┐                                        │
│  │  [Cached Map Tiles]        │                                        │
│  │                            │                                        │
│  │  ⚠️ Offline - showing      │                                        │
│  │     cached data            │                                        │
│  │                            │                                        │
│  │  Last updated: 2h ago      │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 7. WhatsApp Blast Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                      WHATSAPP BLAST FLOW                                 │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  TRIGGER (from Panic)                                                   │
│         │                                                                │
│         ▼                                                                │
│  ┌─────────────┐                                                        │
│  │  Prepare    │  Build message with:                                  │
│  │  Message    │  - Location link                                      │
│  │             │  - Timestamp                                          │
│  │             │  - Distress text                                      │
│  └──────┬──────┘                                                        │
│         │                                                                │
│         ▼                                                                │
│  ┌─────────────┐     ┌─────────────┐                                   │
│  │  WhatsApp   │────▶│  Sending    │                                   │
│  │  Available? │ YES │  via WA API │                                   │
│  └──────┬──────┘     └──────┬──────┘                                   │
│         │ NO                │                                           │
│         ▼                   │                                           │
│  ┌─────────────┐            │                                           │
│  │  SMS        │            │                                           │
│  │  Fallback   │            │                                           │
│  └──────┬──────┘            │                                           │
│         │                   │                                           │
│         └───────────────────┘                                           │
│                   │                                                      │
│                   ▼                                                      │
│            ┌─────────────┐                                              │
│            │  Delivery   │                                              │
│            │  Tracking   │                                              │
│            └─────────────┘                                              │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 8. Subscription States

```
┌─────────────────────────────────────────────────────────────────────────┐
│                      SUBSCRIPTION STATES                                 │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  TRIAL (7 days)                                                         │
│  ┌────────────────────────────┐                                        │
│  │  🎁 Trial: 5 days left     │                                        │
│  │  All features unlocked     │                                        │
│  │  [Subscribe Now - R29/mo]  │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
│  ACTIVE                                                                 │
│  ┌────────────────────────────┐                                        │
│  │  ✓ Guardian Premium        │                                        │
│  │  Renews: 15 Mar 2026       │                                        │
│  │  [Manage Subscription]     │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
│  EXPIRED                                                                │
│  ┌────────────────────────────┐                                        │
│  │  ⚠️ Subscription expired   │                                        │
│  │  Limited features active   │                                        │
│  │  [Renew Now - R29/mo]      │                                        │
│  │                            │                                        │
│  │  Note: Panic button        │                                        │
│  │  always works (safety)     │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 9. Navigation Structure

```
┌─────────────────────────────────────────────────────────────────────────┐
│                      BOTTOM NAVIGATION                                   │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  🏠 Home        Main dashboard, panic button, mode toggle               │
│  📍 Radar       Risk map, heatmaps, incident reports                    │
│  🛡️ Safety      Emergency contacts, geofences, guides                   │
│  👥 Circle      Family circle, location sharing (Phase 3)               │
│  ⚙️ Settings    Profile, subscription, preferences                      │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## 10. Error States

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         ERROR HANDLING                                   │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  NETWORK ERROR                                                          │
│  ┌────────────────────────────┐                                        │
│  │  📡 No connection          │                                        │
│  │                            │                                        │
│  │  Don't worry - panic       │                                        │
│  │  works via SMS             │                                        │
│  │                            │                                        │
│  │  [Retry] [Work Offline]    │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
│  GPS ERROR                                                              │
│  ┌────────────────────────────┐                                        │
│  │  📍 Location unavailable   │                                        │
│  │                            │                                        │
│  │  Using last known location │                                        │
│  │  (5 min ago)               │                                        │
│  │                            │                                        │
│  │  [Enable GPS] [Continue]   │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
│  SMS FAILED                                                             │
│  ┌────────────────────────────┐                                        │
│  │  ⚠️ SMS not sent           │                                        │
│  │                            │                                        │
│  │  Alert queued - will send  │                                        │
│  │  when signal improves      │                                        │
│  │                            │                                        │
│  │  [Retry Now]               │                                        │
│  └────────────────────────────┘                                        │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```
