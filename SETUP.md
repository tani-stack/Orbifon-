# Orbifon Setup Guide

## Quick Start (5 Minutes)

### 1. Get Groq API Key (Free — No Credit Card)
Go to [console.groq.com/keys](https://console.groq.com/keys) and create a free API key. This powers the AI Guardian (Llama Guard).

### 2. Clone & Configure
```bash
git clone https://github.com/tani-stack/Orbifon.git
cd Orbifon
cp .env.example .env
# Edit .env — fill in your GROQ_API_KEY and passwords
```

### 3. Start Supabase + Orbifon Services
```bash
cd backend/docker
docker compose up -d
```

This starts:
- Supabase (Auth, DB, REST API, Realtime) on port 8000
- Orbifon AI Guardian (Llama Guard) on port 8000
- Orbifon Workspace Server (Notepad) on port 8080
- Orbifon Lofi Stream on port 8001

### 4. Start Flutter App
```bash
cd frontend
flutter run
```

### 5. Create First User
Open the app → Sign up with email → Set username → Start posting!

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                   ORBIFON APP                           │
├─────────────────────────────────────────────────────────┤
│  Flutter Frontend (iOS/Android)                         │
│  ├── Feed (Chronological, Anti-Algorithm)               │
│  ├── Campus Hubs (Domain-Verified)                      │
│  ├── Notepad (Realtime Collaboration)                   │
│  ├── DMs (Private Messaging)                            │
│  └── Profile (Follow/Like System)                       │
└──────────────┬──────────────────────────────┬───────────┘
               │                              │
    ┌──────────▼──────────┐    ┌──────────────▼──────────┐
    │  Supabase Backend   │    │  Orbifon Custom Services │
    │  Port 8000          │    │                          │
    │  ├── PostgreSQL     │    │  AI Guardian (Llama Guard│
    │  ├── GoTrue (Auth)  │    │  via Groq) — Port 8000   │
    │  ├── PostgREST      │    │  Workspace Server — 8080 │
    │  └── Realtime       │    │  Lofi Stream — Port 8001 │
    └─────────────────────┘    └──────────────────────────┘
```

---

## AI Guardian (Llama Guard)

The AI Guardian uses **Meta's Llama Guard 3 8B** model running on **Groq Cloud** (free tier).

### What it blocks:
| Category | Example |
|----------|---------|
| S1 Violent Crimes | Threats, violence incitement |
| S2 Non-Violent Crimes | Fraud, scams |
| S4 Child Exploitation | Any exploitation content |
| S5 Defamation | Bullying, harassment |
| S10 Hate | Hate speech, discrimination |
| S11 Self-Harm | Suicide encouragement |
| S12 Sexual Content | Explicit material |
| EXAM_LEAK | Cheating materials |
| PAID_HOMEWORK | Selling assignments |
| SCAM | Fake services targeting students |

### If Llama Guard is offline:
- **Fail-safe mode**: Content is allowed (don't block legitimate posts)
- Service auto-retries on next request

---

## Database Schema

Key tables: `profiles`, `posts`, `follows`, `likes`, `comments`, `conversations`, `messages`, `notifications`, `content_flags`, `hubs`, `channels`

All tables have **Row Level Security (RLS)** enabled.

---

## Troubleshooting

### Docker Compose won't start
```bash
docker compose down
docker system prune -f
docker compose up -d
```

### AI Guardian not responding
```bash
# Check if service is running
curl http://localhost:8000/health

# Check Groq API key
echo $GROQ_API_KEY
```

### Flutter app can't connect
- Make sure Supabase is running: `docker compose ps`
- Check that port 8000 is free
- Run `flutter clean && flutter run`
