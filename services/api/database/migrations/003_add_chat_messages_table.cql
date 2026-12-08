-- ==========================================================
--  Chatia AI - ScyllaDB migration: add chat_messages table
-- ==========================================================

-- 3. Chat Messages Table (Optimized for High-Throughput Time-Series Queries)
-- Partition Key: session_id
-- Clustering Key: timestamp, message_id (Automatically orders messages chronologically)
CREATE TABLE IF NOT EXISTS chatai.chat_messages (
    session_id text,
    timestamp timestamp,
    message_id text,
    user_id text,
    role text,                  -- 'user', 'assistant', 'system'
    content text,
    PRIMARY KEY ((session_id), timestamp, message_id)
) WITH CLUSTERING ORDER BY (timestamp ASC);