-- ==========================================================
--  Chatia AI - ScyllaDB migration: add users table
-- ==========================================================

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