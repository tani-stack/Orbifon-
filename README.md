# Orbifon: The Elite Student Republic Social Network

Orbifon is a unified, high-performance social ecosystem built for privacy, academic collaboration, and non-algorithmic discovery.

## Unified Architecture

Orbifon is structured into three core proprietary modules:

- **`/backend`**: Powered by a custom Supabase-driven PostgreSQL engine with advanced Trigram search and real-time triggers.
- **`/realtime`**: A dedicated synchronization engine for collaborative workspaces and live student interaction.
- **`/core-ai`**: The proprietary AI Guardian and Audio Intelligence layer for security and academic integrity.

## Core Feature Matrix

1. **Anti-Algorithm Feed**: Strictly chronological delivery powered by optimized Postgres B-Tree indexing.
2. **Global Student Search**: Trigram-based search engine allowing students to find peers, campus hubs, and resources instantly.
3. **Collaborative Canvas**: Real-time multiplayer document editing for collective assignment writing.
4. **AI Guardian Layer**: Pre-transactional interception of toxicity, scams, and exam leaks.
5. **Campus Discovery**: Verified campus hubs with domain-level gatekeeping.
6. **Pure Engagement**: Focus on Followers, Likes, and Nested Comments—zero ranking or competitive scoring.

## Technical Specifications

- **Database**: PostgreSQL with `pg_trgm` for fuzzy search.
- **Real-time**: Yjs-based CRDT for zero-conflict collaboration.
- **Security**: Deno Edge Functions for AI-driven moderation.
- **Orchestration**: Unified Docker Compose for instant deployment.

---
© 2026 Orbifon Republic. All Rights Reserved.
