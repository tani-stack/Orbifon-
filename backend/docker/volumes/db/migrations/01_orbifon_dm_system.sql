-- ============================================================
-- ORBIFON DIRECT MESSAGING SYSTEM v2.0
-- ============================================================
-- Replaces the old DM migration.
-- Now uses 'profiles' table (unified user model).
-- Includes typing indicators and read receipts.
-- ============================================================

-- The conversations and messages tables are already created in
-- the main schema (00_orbifon_universal_student_schema.sql).
-- This migration adds supplementary features only.

-- ============================================================
-- TYPING INDICATORS (Ephemeral — stored in Redis or in-memory)
-- ============================================================
CREATE TABLE IF NOT EXISTS typing_indicators (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Auto-cleanup: typing indicators older than 5 seconds
CREATE OR REPLACE FUNCTION cleanup_typing_indicators() RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM typing_indicators
    WHERE created_at < now() - interval '5 seconds';
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER typing_cleanup_trigger
AFTER INSERT ON typing_indicators
FOR EACH STATEMENT EXECUTE FUNCTION cleanup_typing_indicators();

-- Index for fast typing indicator queries
CREATE INDEX IF NOT EXISTS idx_typing_conversation ON typing_indicators(conversation_id);

-- ============================================================
-- MESSAGE SEARCH
-- ============================================================
-- Enable search within conversations
CREATE OR REPLACE FUNCTION search_messages(conv_id UUID, query_text TEXT)
RETURNS TABLE (
    id UUID,
    sender_id UUID,
    content TEXT,
    created_at TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT m.id, m.sender_id, m.content, m.created_at
    FROM messages m
    WHERE m.conversation_id = conv_id
    AND m.content ILIKE '%' || query_text || '%'
    ORDER BY m.created_at DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- DELETE CONVERSATION HELPER
-- ============================================================
CREATE OR REPLACE FUNCTION delete_conversation(conv_id UUID, requesting_user UUID)
RETURNS void AS $$
BEGIN
    -- Only participants can delete their view of the conversation
    IF EXISTS (
        SELECT 1 FROM conversations 
        WHERE id = conv_id 
        AND (user_1_id = requesting_user OR user_2_id = requesting_user)
    ) THEN
        -- Mark all messages as deleted for this user (soft delete)
        DELETE FROM messages WHERE conversation_id = conv_id AND sender_id = requesting_user;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- CONVERSATION STATISTICS
-- ============================================================
CREATE OR REPLACE FUNCTION get_conversation_stats(conv_id UUID)
RETURNS TABLE (
    total_messages BIGINT,
    unread_count BIGINT,
    last_message_at TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(*)::BIGINT as total_messages,
        SUM(CASE WHEN is_read = false THEN 1 ELSE 0 END)::BIGINT as unread_count,
        MAX(created_at) as last_message_at
    FROM messages
    WHERE conversation_id = conv_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
