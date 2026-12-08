package domain

import "time"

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
	ID        string    `json:"id"`
	Model     string    `json:"model"`
	ImageURL  string    `json:"imageUrl"`
	Prompt    string    `json:"prompt"`
	Status    string    `json:"status"`
	CreatedAt time.Time `json:"createdAt"`
}

// Image represents a generated AI image stored for a user
type Image struct {
	ID        string    `json:"id"`
	UserID    string    `json:"userId"`
	Prompt    string    `json:"prompt"`
	Model     string    `json:"model"`
	ImageURL  string    `json:"imageUrl"`
	Width     int       `json:"width"`
	Height    int       `json:"height"`
	Steps     int       `json:"steps"`
	Status    string    `json:"status"`
	CreatedAt time.Time `json:"createdAt"`
}

// ImageRepository defines the interface for image data access
type ImageRepository interface {
	Create(image *Image) error
	GetByID(id string) (*Image, error)
	GetByUserID(userID string, limit, offset int) ([]*Image, error)
	Delete(id string) error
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