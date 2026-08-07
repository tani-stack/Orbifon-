# Orbifon Production-Ready Architecture & Military-Grade Security Specification

## 1. Executive Summary & Vision

Orbifon has been engineered from the ground up to be a sovereign, highly secure, non-algorithmic social ecosystem inspired by Mastodon's decentralization model [2], ActivityPub federation standards [7], and military-grade security hardening. Designed initially for elite academic and professional republic networks, this production-grade architecture combines PostgreSQL performance indexing [204], real-time Yjs CRDT synchronization [25], Deno-powered AI guardianship [13], and zero-trust cryptographic verification.

---

## 2. Core Architectural Modules

The production architecture is partitioned into four decoupled, containerized services managed via unified orchestration:

| Module | Primary Technology | Purpose & Capabilities |
| :--- | :--- | :--- |
| **`/backend`** | PostgreSQL 17 + PostgREST + Kong Gateway | Relational persistence, Supabase Auth (GoTrue), Trigram full-text search [9], and RESTful API routing [147]. |
| **`/realtime`** | Node.js + Yjs CRDT WebSocket Server | Zero-conflict real-time collaborative document editing and live WebSocket messaging [175] [178]. |
| **`/core-ai`** | Deno Edge Runtime + Groq API | Pre-transactional AI Guardian intercepting toxicity, scams, and policy violations [65] [68]. |
| **`/frontend`** | React / Flutter + TailwindCSS | Responsive, distraction-free user interface featuring chronological feeds and encrypted DMs. |

---

## 3. Military-Grade Security Framework

To protect user data and ensure absolute integrity against sophisticated threat vectors, Orbifon implements a multi-layered security posture:

### 3.1 Transport & Cryptographic Protection
- **TLS 1.3 Enforcement**: All ingress and inter-service communications are encrypted using strict TLS 1.3 ciphers with Perfect Forward Secrecy (PFS).
- **End-to-End Encrypted DMs**: Direct messages utilize client-side asymmetric key exchange (Curve25519) combined with AES-GCM-256 for message payload encryption.
- **Argon2id Password Hashing**: User authentication credentials are protected using Argon2id with strict memory and iteration parameters to prevent GPU-based brute-force attacks.

### 3.2 Application Layer Defense
- **Strict Content Security Policy (CSP)**: Disables inline scripts, restricts script execution to trusted domains, and blocks unauthorized framing (preventing clickjacking).
- **CSRF & Anti-XSS Sanitization**: All user inputs undergo DOMPurify sanitization and token-based anti-CSRF verification on state-changing requests.
- **Advanced Rate Limiting**: Kong API Gateway enforces IP- and user-based token bucket rate limiting to thwart Denial-of-Service (DoS) and credential stuffing attacks.

### 3.3 Autonomous AI Guardian Moderation
- Pre-transactional middleware intercepts posts and messages before database persistence [188].
- Real-time classification flags toxicity, hate speech, unauthorized exam leaks, and commercial scams within sub-200ms latency [208].

---

## 4. Decentralization & Federation (Mastodon Inspiration)

Orbifon adopts core tenets of the ActivityPub open standard [7]:
- **Federated Identity**: Users possess unique actor identifiers (`@username@instance.orbifon.net`) enabling cross-instance interaction.
- **Domain Gatekeeping**: Institutional hubs utilize strict email domain validation (`.edu`, `.ac.in`) to establish verified academic and professional communities [43].
- **Anti-Algorithm Chronological Feed**: Zero algorithmic manipulation or engagement bait ranking; posts are served strictly in reverse chronological order via high-performance B-Tree indexes [33] [204].

---

## 5. Deployment & Production Readiness

The platform is fully containerized and ready for instant deployment via Docker Compose or Kubernetes orchestration:

```bash
# Production Deployment Command
cd backend/docker
cp .env.example .env
docker compose up -d --build
```

© 2026 Orbifon Republic. All Rights Reserved.
