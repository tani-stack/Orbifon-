-- ORBIFON UNIFIED PRODUCTION SCHEMA v2.0
-- Inspired by Mastodon (Discovery) and Bluesky (Decentralized Identity)

-- Enable Postgres Extensions for Advanced Search
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. UNIFIED USERS & PROFILES
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    bio TEXT,
    campus_name TEXT,
    verified_domain TEXT,
    search_vector tsvector, -- For Full-Text Search
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 2. DISCOVERY & SEARCH INDEXING
CREATE INDEX idx_profiles_username_trgm ON profiles USING gin (username gin_trgm_ops);
CREATE INDEX idx_profiles_full_text ON profiles USING gin (search_vector);

-- 3. UNIVERSAL POSTS SYSTEM (Anti-Algorithm)
CREATE TABLE posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    author_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    media_urls TEXT[], -- Support for multi-format (Images, PDFs)
    post_type TEXT CHECK (post_type IN ('thread', 'meme', 'resource', 'audio_stage')),
    likes_count INT DEFAULT 0,
    comments_count INT DEFAULT 0,
    shares_count INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Optimized Chronological Feed Index
CREATE INDEX idx_posts_latest_feed ON posts (created_at DESC);

-- 4. SOCIAL ENGAGEMENT LAYER
CREATE TABLE follows (
    follower_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    following_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (follower_id, following_id)
);

CREATE TABLE likes (
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, post_id)
);

CREATE TABLE comments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
    parent_id UUID REFERENCES comments(id), -- Nested Comments support
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 5. AUTOMATED COUNTERS (Performance Optimization)
CREATE OR REPLACE FUNCTION handle_post_stats() RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        IF (TG_TABLE_NAME = 'likes') THEN
            UPDATE posts SET likes_count = likes_count + 1 WHERE id = NEW.post_id;
        ELSIF (TG_TABLE_NAME = 'comments') THEN
            UPDATE posts SET comments_count = comments_count + 1 WHERE id = NEW.post_id;
        END IF;
    ELSIF (TG_OP = 'DELETE') THEN
        IF (TG_TABLE_NAME = 'likes') THEN
            UPDATE posts SET likes_count = likes_count - 1 WHERE id = OLD.post_id;
        ELSIF (TG_TABLE_NAME = 'comments') THEN
            UPDATE posts SET comments_count = comments_count - 1 WHERE id = OLD.post_id;
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_likes_stats AFTER INSERT OR DELETE ON likes FOR EACH ROW EXECUTE FUNCTION handle_post_stats();
CREATE TRIGGER trg_comments_stats AFTER INSERT OR DELETE ON comments FOR EACH ROW EXECUTE FUNCTION handle_post_stats();

-- 6. DISCOVERY ENGINE (Trending Topics without Algorithms)
-- Based on pure volume in the last 24 hours
CREATE VIEW discovery_trending_tags AS
SELECT 
    regexp_matches(content, '#\w+', 'g') as tag,
    count(*) as volume
FROM posts
WHERE created_at > now() - interval '24 hours'
GROUP BY tag
ORDER BY volume DESC;
