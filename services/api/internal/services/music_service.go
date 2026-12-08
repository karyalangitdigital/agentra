package services

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"strings"
	"time"

	"agentra/services/api/internal/config"
	"agentra/services/api/internal/domain"

	"github.com/google/uuid"
)

type MusicService struct {
	cfg         *config.Config
	repo        domain.MusicRepository
	authService *AuthService
	httpClient  *http.Client
}

func NewMusicService(
	cfg *config.Config,
	repo domain.MusicRepository,
	authService *AuthService,
) *MusicService {
	return &MusicService{
		cfg:         cfg,
		repo:        repo,
		authService: authService,
		httpClient: &http.Client{
			Timeout: 120 * time.Second,
		},
	}
}

// IsMusicIntent detects if user message is a music generation request
func (s *MusicService) IsMusicIntent(prompt string) (bool, string, bool) {
	trimmed := strings.TrimSpace(prompt)
	lower := strings.ToLower(trimmed)

	// Indonesian keywords
	idPrefixes := []string{
		"buatkan saya musik",
		"buatkan saya lagu",
		"buatkan musik",
		"buatkan lagu",
		"buat musik",
		"buat lagu",
		"bikinin musik",
		"bikinin lagu",
		"bikin musik",
		"bikin lagu",
		"ciptakan musik",
		"ciptakan lagu",
		"generate musik",
		"generate lagu",
		"komposisi musik",
		"buat instrumen",
	}

	// English keywords
	enPrefixes := []string{
		"generate a song about",
		"generate a song of",
		"generate a song",
		"generate music about",
		"generate music for",
		"generate music",
		"create a song about",
		"create a song",
		"create music about",
		"create music",
		"compose a song about",
		"compose a song",
		"compose music",
		"make a song about",
		"make a song",
		"make music",
	}

	isInstrumental := strings.Contains(lower, "instrumen") || strings.Contains(lower, "instrumental") || strings.Contains(lower, "tanpa vokal") || strings.Contains(lower, "no vocal")

	for _, prefix := range idPrefixes {
		if strings.HasPrefix(lower, prefix) {
			cleanPrompt := strings.TrimSpace(trimmed[len(prefix):])
			cleanPrompt = strings.TrimPrefix(cleanPrompt, ":")
			cleanPrompt = strings.TrimPrefix(cleanPrompt, "tentang")
			cleanPrompt = strings.TrimPrefix(cleanPrompt, "mengenai")
			cleanPrompt = strings.TrimSpace(cleanPrompt)
			if cleanPrompt != "" {
				return true, cleanPrompt, isInstrumental
			}
			return true, trimmed, isInstrumental
		}
	}

	for _, prefix := range enPrefixes {
		if strings.HasPrefix(lower, prefix) {
			cleanPrompt := strings.TrimSpace(trimmed[len(prefix):])
			cleanPrompt = strings.TrimPrefix(cleanPrompt, ":")
			cleanPrompt = strings.TrimSpace(cleanPrompt)
			if cleanPrompt != "" {
				return true, cleanPrompt, isInstrumental
			}
			return true, trimmed, isInstrumental
		}
	}

	// Regex for phrases like "lagu [genre/tema] dong/plis"
	reMusic := regexp.MustCompile(`(?i)^(tolong\s+)?(buatkan|bikinin|bikin|ciptakan)\s+(musik|lagu)\s+(.+)`)
	if matches := reMusic.FindStringSubmatch(trimmed); len(matches) >= 5 {
		return true, strings.TrimSpace(matches[4]), isInstrumental
	}

	return false, "", false
}

// GenerateMusic calls Kie AI Suno V6 API and polls until tracks are ready
func (s *MusicService) GenerateMusic(ctx context.Context, req domain.MusicGenRequest, userID string) (*domain.MusicGenResponse, error) {
	apiKey := s.cfg.KieAPIKey
	if apiKey == "" {
		return nil, errors.New("kie AI API key is not configured on server")
	}

	model := req.Model
	if model == "" {
		model = s.cfg.KieSunoModel
	}
	if model == "" {
		model = "V6"
	}

	callBackUrl := req.CallBackURL
	if callBackUrl == "" {
		callBackUrl = "https://api.kie.ai/callback"
	}

	promptText := strings.TrimSpace(req.Prompt)

	payloadMap := map[string]interface{}{
		"prompt":       promptText,
		"customMode":   req.CustomMode,
		"instrumental": req.Instrumental,
		"model":        model,
		"callBackUrl":  callBackUrl,
	}
	if req.Title != "" {
		payloadMap["title"] = req.Title
	}
	if req.Tags != "" {
		payloadMap["tags"] = req.Tags
	}

	jsonBytes, err := json.Marshal(payloadMap)
	if err != nil {
		return nil, fmt.Errorf("failed to encode request payload: %w", err)
	}

	// 1. Submit task to Kie AI Suno endpoint
	httpReq, err := http.NewRequestWithContext(ctx, "POST", "https://api.kie.ai/api/v1/generate", bytes.NewBuffer(jsonBytes))
	if err != nil {
		return nil, fmt.Errorf("failed to create http request: %w", err)
	}

	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("Authorization", "Bearer "+apiKey)
	httpReq.Header.Set("User-Agent", "Agentra-Backend/1.0")

	resp, err := s.httpClient.Do(httpReq)
	if err != nil {
		return nil, fmt.Errorf("http request failed: %w", err)
	}
	defer resp.Body.Close()

	bodyBytes, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("failed to read response: %w", err)
	}

	var submitResp domain.KieAISunoResponse
	if err := json.Unmarshal(bodyBytes, &submitResp); err != nil {
		return nil, fmt.Errorf("failed to parse submit response: %w (%s)", err, string(bodyBytes))
	}

	if submitResp.Code != 200 || submitResp.Data == nil || submitResp.Data.TaskID == "" {
		return nil, fmt.Errorf("kie AI task submission failed: %s", submitResp.Msg)
	}

	taskID := submitResp.Data.TaskID

	// 2. Poll until task completes (up to 90 seconds)
	pollURL := fmt.Sprintf("https://api.kie.ai/api/v1/generate/record-info?taskId=%s", taskID)
	ticker := time.NewTicker(3 * time.Second)
	defer ticker.Stop()

	timeout := time.After(90 * time.Second)

	for {
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-timeout:
			return nil, fmt.Errorf("music generation timed out after 90 seconds")
		case <-ticker.C:
			pollReq, err := http.NewRequestWithContext(ctx, "GET", pollURL, nil)
			if err != nil {
				continue
			}
			pollReq.Header.Set("Authorization", "Bearer "+apiKey)
			pollReq.Header.Set("User-Agent", "Agentra-Backend/1.0")

			pollResp, err := s.httpClient.Do(pollReq)
			if err != nil {
				continue
			}

			pollBody, err := io.ReadAll(pollResp.Body)
			pollResp.Body.Close()
			if err != nil {
				continue
			}

			var statusResp domain.KieAISunoResponse
			if err := json.Unmarshal(pollBody, &statusResp); err != nil {
				continue
			}

			if statusResp.Data != nil {
				// Check for error
				if statusResp.Data.ErrorMessage != nil && *statusResp.Data.ErrorMessage != "" {
					return nil, fmt.Errorf("suno generation error: %s", *statusResp.Data.ErrorMessage)
				}

				// Check if sunoData is ready
				if statusResp.Data.Response != nil && len(statusResp.Data.Response.SunoData) > 0 {
					var tracks []domain.MusicTrack
					for _, item := range statusResp.Data.Response.SunoData {
						if item.AudioURL != "" {
							lyrics := strings.TrimSpace(item.Prompt)
							if lyrics == "" {
								lyrics = strings.TrimSpace(item.Lyric)
							}
							if lyrics == "" {
								lyrics = strings.TrimSpace(item.Lyrics)
							}

							tracks = append(tracks, domain.MusicTrack{
								ID:        item.ID,
								Title:     item.Title,
								Tags:      item.Tags,
								Lyrics:    lyrics,
								Duration:  item.Duration,
								AudioURL:  item.AudioURL,
								ImageURL:  item.ImageURL,
								ModelName: item.ModelName,
							})
						}
					}

					if len(tracks) > 0 {
						musicID := uuid.New().String()
						now := time.Now()

						// Save first track to database (or all tracks)
						for _, track := range tracks {
							music := &domain.Music{
								ID:        musicID,
								UserID:    userID,
								Prompt:    promptText,
								Title:     track.Title,
								Tags:      track.Tags,
								Lyrics:    track.Lyrics,
								Duration:  track.Duration,
								AudioURL:  track.AudioURL,
								ImageURL:  track.ImageURL,
								ModelName: track.ModelName,
								Status:    "completed",
								CreatedAt: now,
							}
							if err := s.repo.Create(music); err != nil {
								fmt.Printf("Failed to save music to database: %v\n", err)
							}
						}

						return &domain.MusicGenResponse{
							TaskID:    taskID,
							Status:    "SUCCESS",
							Prompt:    promptText,
							Model:     model,
							Tracks:    tracks,
							CreatedAt: now,
						}, nil
					}
				}
			}
		}
	}
}

func (s *MusicService) ListMusic(userID string, limit, offset int) ([]*domain.Music, error) {
	return s.repo.GetByUserID(userID, limit, offset)
}

func (s *MusicService) GetMusic(userID, musicID string) (*domain.Music, error) {
	music, err := s.repo.GetByID(musicID)
	if err != nil {
		return nil, err
	}
	if music.UserID != userID {
		return nil, errors.New("unauthorized: music belongs to another user")
	}
	return music, nil
}

func (s *MusicService) DeleteMusic(userID, musicID string) error {
	music, err := s.repo.GetByID(musicID)
	if err != nil {
		return err
	}
	if music.UserID != userID {
		return errors.New("unauthorized: music belongs to another user")
	}
	return s.repo.Delete(musicID)
}