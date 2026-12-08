-- ==========================================================
--  Chatia AI - ScyllaDB Database Schema
-- ==========================================================

-- 1. Create Keyspace
CREATE KEYSPACE IF NOT EXISTS chatai
WITH replication = {
    'class': 'SimpleStrategy',
    'replication_factor': 1
};

-- 2. Users Table
CREATE TABLE IF NOT EXISTS chatai.users (
    email text PRIMARY KEY,
    id text,
    name text,
    password_hash text,
    phone_number text,
    avatar_url text,
    plan text,
    selected_model text,
    created_at timestamp,
    updated_at timestamp
);

-- Index for searching user by ID if needed
CREATE INDEX IF NOT EXISTS users_id_idx ON chatai.users (id);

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

-- 4. Chat Sessions Summary Table
CREATE TABLE IF NOT EXISTS chatai.chat_sessions (
    user_id text,
    updated_at timestamp,
    session_id text,
    title text,
    last_message text,
    is_pinned boolean,
    category text,
    created_at timestamp,
    PRIMARY KEY ((user_id), updated_at, session_id)
) WITH CLUSTERING ORDER BY (updated_at DESC);
