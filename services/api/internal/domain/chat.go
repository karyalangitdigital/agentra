package domain

import (
	"encoding/json"
	"strings"
	"time"
)

// ChatMessage represents a single message in conversation.
// The Flutter client stores the same data as "text"/"sender", so both field
// names are accepted on input and emitted on output.
type ChatMessage struct {
	ID        string    `json:"id"`
	SessionID string    `json:"sessionId"`
	Role      string    `json:"role"` // "user" | "assistant" | "system"
	Content   string    `json:"content"`
	Timestamp time.Time `json:"timestamp"`
}

// NormalizeSender maps the client's message sender onto the server role.
func NormalizeSender(sender string) string {
	switch strings.ToLower(strings.TrimSpace(sender)) {
	case "ai", "assistant", "bot", "model":
		return "assistant"
	case "user", "human":
		return "user"
	case "system":
		return "system"
	default:
		return strings.ToLower(strings.TrimSpace(sender))
	}
}

func (m *ChatMessage) UnmarshalJSON(data []byte) error {
	type plain ChatMessage
	aux := struct {
		*plain
		Text   string `json:"text"`
		Sender string `json:"sender"`
	}{plain: (*plain)(m)}
	if err := json.Unmarshal(data, &aux); err != nil {
		return err
	}
	if m.Content == "" {
		m.Content = aux.Text
	}
	if m.Role == "" && aux.Sender != "" {
		m.Role = NormalizeSender(aux.Sender)
	}
	return nil
}

func (m ChatMessage) MarshalJSON() ([]byte, error) {
	sender := m.Role
	if sender == "assistant" {
		sender = "ai"
	}
	return json.Marshal(struct {
		ID        string    `json:"id"`
		SessionID string    `json:"sessionId"`
		Role      string    `json:"role"`
		Content   string    `json:"content"`
		Text      string    `json:"text"`
		Sender    string    `json:"sender"`
		Timestamp time.Time `json:"timestamp"`
	}{
		ID:        m.ID,
		SessionID: m.SessionID,
		Role:      m.Role,
		Content:   m.Content,
		Text:      m.Content,
		Sender:    sender,
		Timestamp: m.Timestamp,
	})
}

// ChatSession represents a complete conversation session saved for a user
type ChatSession struct {
	ID          string        `json:"id"`
	UserID      string        `json:"userId"`
	Title       string        `json:"title"`
	LastMessage string        `json:"lastMessage"`
	LastUpdated time.Time     `json:"lastUpdated"`
	IsPinned    bool          `json:"isPinned"`
	Category    string        `json:"category"`
	Messages    []ChatMessage `json:"messages"`
}

// ChatRepository defines the interface for chat data access
type ChatRepository interface {
	CreateSession(session *ChatSession) error
	GetSession(id string) (*ChatSession, error)
	GetSessionsByUserID(userID string, limit, offset int) ([]*ChatSession, error)
	UpdateSession(session *ChatSession) error
	DeleteSession(id string) error
	AddMessage(sessionID string, msg *ChatMessage) error
	GetMessages(sessionID string, limit, offset int) ([]*ChatMessage, error)
}

// OpenAIMessage structure for deepinfra/openai compatible API
type OpenAIMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

// OpenAIRequest structure
type OpenAIRequest struct {
	Model       string          `json:"model"`
	Messages    []OpenAIMessage `json:"messages"`
	Stream      bool            `json:"stream"`
	Temperature float64         `json:"temperature,omitempty"`
}

// OpenAIStreamChunk structure
type OpenAIStreamChunk struct {
	ID      string `json:"id"`
	Object  string `json:"object"`
	Choices []struct {
		Delta struct {
			Content string `json:"content"`
		} `json:"delta"`
		FinishReason *string `json:"finish_reason"`
	} `json:"choices"`
}

// ChatRequest payload for streaming or synchronous AI completion
type ChatRequest struct {
	SessionID string        `json:"sessionId,omitempty"`
	Messages  []ChatMessage `json:"messages" binding:"required"`
	Model     string        `json:"model,omitempty"`
	Stream    bool          `json:"stream"`
}