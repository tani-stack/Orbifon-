-- Create 'hubs' table
CREATE TABLE hubs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Create 'channels' table
CREATE TABLE channels (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    hub_id UUID REFERENCES hubs(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE (hub_id, name)
);

-- Create 'posts' table
CREATE TABLE posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    channel_id UUID REFERENCES channels(id) ON DELETE CASCADE,
    author_id UUID NOT NULL, -- Assuming a 'users' table exists or will be created by Supabase auth
    content TEXT NOT NULL,
    post_type TEXT NOT NULL, -- e.g., 'thread', 'meme', 'resource_block'
    upvotes_count INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Create the composite sorting index for posts
CREATE INDEX idx_orbifon_posts_demo_feed ON posts (created_at DESC, upvotes_count DESC);
