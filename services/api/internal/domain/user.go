package domain

import (
	"time"
)

// User represents an authenticated user in Agentra AI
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

// UserRepository defines the interface for user data access
type UserRepository interface {
	Create(user *User) error
	GetByID(id string) (*User, error)
	GetByEmail(email string) (*User, error)
	Update(user *User) error
	Delete(id string) error
}

// AuthService interface (for dependency injection in services)
type AuthServiceInterface interface {
	ValidateAccessToken(token string) (string, error)
	GetUserByID(userID string) (*User, error)
}

// RefreshToken represents a refresh token for JWT rotation
type RefreshToken struct {
	ID        string    `json:"id"`
	UserID    string    `json:"userId"`
	TokenHash string    `json:"-"`
	ExpiresAt time.Time `json:"expiresAt"`
	CreatedAt time.Time `json:"createdAt"`
	Revoked   bool      `json:"revoked"`
	Reused    bool      `json:"reused"`
}

// RefreshTokenRepository defines the interface for refresh token data access
type RefreshTokenRepository interface {
	Create(token *RefreshToken) error
	GetByTokenHash(hash string) (*RefreshToken, error)
	Revoke(id string) error
	MarkReused(id string) error
}