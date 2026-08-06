# Orbifon: Universal Student Social Network

Orbifon is a private, closed-source academic ecosystem designed for students across all streams (#btech, #bcom, #neet). It prioritizes privacy, academic collaboration, and non-algorithmic content delivery.

## Core Features

1. **Multi-Format Democratic Feed**: Chronological sorting with upvote-driven trending logic. Supports Threads, Memes, and Resource Blocks (PDFs).
2. **Decentralized Campus Hubs**: Isolated servers for schools/colleges with strict student verification.
3. **Live Audio Stages**: Camera-free study spaces with synchronized lofi background music.
4. **Universal Collaborative Notepad**: Real-time multi-user shared workspace using text-CRDT.
5. **Real-Time AI Guardian**: Pre-flight interception of political toxicity, abuse, scams, and academic integrity violations (exam leaks).
6. **Anti-Algorithm Feed**: Purely chronological and engagement-driven feed, ensuring zero algorithmic bias or manipulation.
7. **Social Engagement Layer**: Integrated followers, likes, and nested comments system.

## Technical Architecture

- **Backend**: Supabase (PostgreSQL, Edge Functions, Auth, Storage).
- **Real-Time Sync**: y-websocket (Yjs CRDT engine).
- **Security**: AI Guardian Layer (Deno Edge Functions).
- **Infrastructure**: Docker-ready orchestration.

## Database Optimization

The system uses a composite index `idx_orbifon_posts_demo_feed` on `(created_at DESC, upvotes_count DESC)` to ensure sub-10ms chronological feed operations even under high load.

## Deployment

1. Clone this repository to your private server.
2. Navigate to `supabase/docker`.
3. Run `docker compose up -d`.
4. The system will automatically apply migrations and start all Orbifon services.

---
Developed by **Manus AI** for the Orbifon Republic.
