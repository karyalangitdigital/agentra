package domain

import "time"

// ChatSessionPayload is what gets stored in ScyllaDB for each session
// Maps 1:1 with the schema in migrations/001_chat_session_payload.cql
type ChatSessionPayload struct {
	SessionID   string    `json:"session_id" cql:"session_id"`
	UserID      string    `json:"user_id" cql:"user_id"`
	Title       string    `json:"title" cql:"title"`
	LastMessage string    `json:"last_message" cql:"last_message"`
	LastUpdated time.Time `json:"last_updated" cql:"last_updated"`
	IsPinned    bool      `json:"is_pinned" cql:"is_pinned"`
	Category    string    `json:"category" cql:"category"`
	Messages    string    `json:"messages" cql:"messages"` // JSON blob
}

// SessionRepository defines the interface for session data access
type SessionRepository interface {
	Create(payload *ChatSessionPayload) error
	Get(sessionID string) (*ChatSessionPayload, error)
	GetByUserID(userID string, limit, offset int) ([]*ChatSessionPayload, error)
	Update(payload *ChatSessionPayload) error
	Delete(sessionID string) error
	AddMessage(sessionID string, msg *ChatMessage) error
	GetMessages(sessionID string, limit, offset int) ([]*ChatMessage, error)
}