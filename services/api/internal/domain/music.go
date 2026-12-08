package domain

import "time"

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
	CreatedAt time.Time    `json:"createdAt"`
}

// Music represents a generated music track stored for a user
type Music struct {
	ID        string    `json:"id"`
	UserID    string    `json:"userId"`
	Prompt    string    `json:"prompt"`
	Title     string    `json:"title"`
	Tags      string    `json:"tags"`
	Lyrics    string    `json:"lyrics"`
	Duration  float64   `json:"duration"`
	AudioURL  string    `json:"audioUrl"`
	ImageURL  string    `json:"imageUrl"`
	ModelName string    `json:"modelName"`
	Status    string    `json:"status"`
	CreatedAt time.Time `json:"createdAt"`
}

// MusicRepository defines the interface for music data access
type MusicRepository interface {
	Create(music *Music) error
	GetByID(id string) (*Music, error)
	GetByUserID(userID string, limit, offset int) ([]*Music, error)
	Delete(id string) error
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