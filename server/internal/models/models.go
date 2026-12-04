package models

import (
	"encoding/json"
	"strings"
	"time"
)

// User represents an authenticated user in Chatia AI
type User struct {
	ID            string    `json:"id"`
	Name          string    `json:"name"`
	Email         string    `json:"email"`
	PasswordHash  string    `json:"-"`
	PhoneNumber   string    `json:"phoneNumber,omitempty"`
	AvatarURL     string    `json:"avatarUrl,omitempty"`
	Plan          string    `json:"plan"` // Free Plan, Pro Plan
	SelectedModel string    `json:"selectedModel"`
	CreatedAt     time.Time `json:"createdAt"`
	UpdatedAt     time.Time `json:"updatedAt"`
}

// RegisterRequest payload
type RegisterRequest struct {
	Name     string `json:"name" binding:"required"`
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required,min=6"`
}

// LoginRequest payload
type LoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required"`
}

// AuthResponse returns token and user data
type AuthResponse struct {
	Token string `json:"token"`
	User  User   `json:"user"`
}

// SendOTPRequest payload
type SendOTPRequest struct {
	Email string `json:"email" binding:"required,email"`
}

// VerifyOTPRequest payload
type VerifyOTPRequest struct {
	Email string `json:"email" binding:"required,email"`
	Code  string `json:"code" binding:"required"`
}

// UpdateProfileRequest payload
type UpdateProfileRequest struct {
	Name          *string `json:"name,omitempty"`
	Email         *string `json:"email,omitempty"`
	PhoneNumber   *string `json:"phoneNumber,omitempty"`
	SelectedModel *string `json:"selectedModel,omitempty"`
	Password      *string `json:"password,omitempty"`
	AvatarURL     *string `json:"avatarUrl,omitempty"`
}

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

// ChatRequest payload for streaming or synchronous AI completion
type ChatRequest struct {
	SessionID string        `json:"sessionId,omitempty"`
	Messages  []ChatMessage `json:"messages" binding:"required"`
	Model     string        `json:"model,omitempty"`
	Stream    bool          `json:"stream"`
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

// ImageGenRequest payload for generating AI images
type ImageGenRequest struct {
	Prompt string `json:"prompt" binding:"required"`
	Model  string `json:"model,omitempty"`
	Width  int    `json:"width,omitempty"`
	Height int    `json:"height,omitempty"`
	Steps  int    `json:"steps,omitempty"`
	N      int    `json:"n,omitempty"`
}

// ImageGenResponse represents the output containing generated image URL
type ImageGenResponse struct {
	ID        string `json:"id"`
	Model     string `json:"model"`
	ImageURL  string `json:"imageUrl"`
	Prompt    string `json:"prompt"`
	Status    string `json:"status"`
	CreatedAt string `json:"createdAt"`
}

// TogetherImageAPIResponse from together.xyz API
type TogetherImageAPIResponse struct {
	ID    string `json:"id"`
	Model string `json:"model"`
	Data  []struct {
		URL     string `json:"url"`
		B64JSON string `json:"b64_json,omitempty"`
	} `json:"data"`
	Error *struct {
		Message string `json:"message"`
		Type    string `json:"type"`
	} `json:"error,omitempty"`
}

// MusicGenRequest payload for generating music with Suno V6 via Kie AI
type MusicGenRequest struct {
	Prompt       string `json:"prompt" binding:"required"`
	Title        string `json:"title,omitempty"`
	Tags         string `json:"tags,omitempty"`
	Model        string `json:"model,omitempty"`
	Instrumental bool   `json:"instrumental"`
	CustomMode   bool   `json:"customMode"`
	CallBackURL  string `json:"callBackUrl,omitempty"`
}

// MusicTrack represents a generated Suno music track
type MusicTrack struct {
	ID        string  `json:"id"`
	Title     string  `json:"title"`
	Tags      string  `json:"tags"`
	Lyrics    string  `json:"lyrics"`
	Duration  float64 `json:"duration"`
	AudioURL  string  `json:"audioUrl"`
	ImageURL  string  `json:"imageUrl"`
	ModelName string  `json:"modelName"`
}

// MusicGenResponse represents the output containing generated Suno music tracks
type MusicGenResponse struct {
	TaskID    string       `json:"taskId"`
	Status    string       `json:"status"`
	Prompt    string       `json:"prompt"`
	Model     string       `json:"model"`
	Tracks    []MusicTrack `json:"tracks"`
	CreatedAt string       `json:"createdAt"`
}

// KieAISunoResponse raw response from Kie AI API
type KieAISunoResponse struct {
	Code int    `json:"code"`
	Msg  string `json:"msg"`
	Data *struct {
		TaskID   string `json:"taskId"`
		Status   string `json:"status"`
		Response *struct {
			TaskID   string `json:"taskId"`
			SunoData []struct {
				ID        string  `json:"id"`
				Title     string  `json:"title"`
				Tags      string  `json:"tags"`
				Prompt    string  `json:"prompt"`
				Lyric     string  `json:"lyric"`
				Lyrics    string  `json:"lyrics"`
				Duration  float64 `json:"duration"`
				AudioURL  string  `json:"audio_url"`
				ImageURL  string  `json:"image_url"`
				ModelName string  `json:"model_name"`
			} `json:"sunoData"`
		} `json:"response"`
		ErrorMessage *string `json:"errorMessage"`
	} `json:"data"`
}
