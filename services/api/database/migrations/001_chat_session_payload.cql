-- ==========================================================
--  Chatia AI - ScyllaDB migration: chat_sessions payload columns
--
--  `schema.cql` only runs on a fresh data volume (CREATE TABLE IF NOT
--  EXISTS does not add columns to an existing table), so apply this
--  file to a cluster that was created before the session payload was
--  persisted.
--
--  Order of rollout (backward compatible):
--    1. Apply this migration (adds nullable columns, old code ignores them).
--    2. Deploy the new backend image.
--  Rollback: deploy the previous image; the extra columns stay unused.
--
--  Apply with:
--    docker exec -i agentra_scylladb cqlsh < services/api/database/migrations/001_chat_session_payload.cql
-- ==========================================================

ALTER TABLE chatai.chat_sessions ADD last_message text;
ALTER TABLE chatai.chat_sessions ADD is_pinned boolean;
ALTER TABLE chatai.chat_sessions ADD category text;