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

type ImageService struct {
	cfg         *config.Config
	repo        domain.ImageRepository
	authService *AuthService
	httpClient  *http.Client
}

func NewImageService(
	cfg *config.Config,
	repo domain.ImageRepository,
	authService *AuthService,
) *ImageService {
	return &ImageService{
		cfg:         cfg,
		repo:        repo,
		authService: authService,
		httpClient: &http.Client{
			Timeout: 90 * time.Second,
		},
	}
}

// IsImageIntent detects if user message is an image generation request
func (s *ImageService) IsImageIntent(prompt string) (bool, string) {
	trimmed := strings.TrimSpace(prompt)
	lower := strings.ToLower(trimmed)

	// Indonesian keywords
	idPrefixes := []string{
		"buatkan saya gambar",
		"buatkan gambar",
		"buatkan foto",
		"buat gambar",
		"buat foto",
		"bikinin gambar",
		"bikin gambar",
		"bikin foto",
		"lukiskan",
		"lukis",
		"gambarin",
		"generate gambar",
		"generate foto",
		"ciptakan gambar",
	}

	// English keywords
	enPrefixes := []string{
		"generate an image of",
		"generate image of",
		"generate image",
		"generate picture of",
		"create an image of",
		"create a picture of",
		"create image of",
		"draw a picture of",
		"draw an image of",
		"draw me",
		"draw a",
		"draw an",
		"draw",
		"paint a picture of",
		"paint an image of",
		"paint a",
		"paint",
	}

	for _, prefix := range idPrefixes {
		if strings.HasPrefix(lower, prefix) {
			cleanPrompt := strings.TrimSpace(trimmed[len(prefix):])
			cleanPrompt = strings.TrimPrefix(cleanPrompt, ":")
			cleanPrompt = strings.TrimPrefix(cleanPrompt, "tentang")
			cleanPrompt = strings.TrimPrefix(cleanPrompt, "mengenai")
			cleanPrompt = strings.TrimSpace(cleanPrompt)
			if cleanPrompt != "" {
				return true, cleanPrompt
			}
			return true, trimmed
		}
	}

	for _, prefix := range enPrefixes {
		if strings.HasPrefix(lower, prefix) {
			cleanPrompt := strings.TrimSpace(trimmed[len(prefix):])
			cleanPrompt = strings.TrimPrefix(cleanPrompt, ":")
			cleanPrompt = strings.TrimSpace(cleanPrompt)
			if cleanPrompt != "" {
				return true, cleanPrompt
			}
			return true, trimmed
		}
	}

	// Regex for phrases like "gambar [sesuatu] dong/plis"
	reId := regexp.MustCompile(`(?i)^(tolong\s+)?(buatkan|gambarin|bikin)\s+(gambar|foto|lukisan)\s+(.+)`)
	if matches := reId.FindStringSubmatch(trimmed); len(matches) >= 5 {
		return true, strings.TrimSpace(matches[4])
	}

	return false, ""
}

// GenerateImage calls Together AI's image generation API
func (s *ImageService) GenerateImage(ctx context.Context, req domain.ImageGenRequest, userID string) (*domain.ImageGenResponse, error) {
	apiKey := s.cfg.TogetherAPIKey
	if apiKey == "" {
		return nil, errors.New("together AI API key is not configured on server")
	}

	model := req.Model
	if model == "" {
		model = s.cfg.TogetherImageModel
	}
	if model == "" {
		model = "Rundiffusion/Juggernaut-Lightning-Flux"
	}

	width := req.Width
	if width <= 0 {
		width = 1344
	}
	height := req.Height
	if height <= 0 {
		height = 768
	}
	steps := req.Steps
	if steps <= 0 {
		steps = 4
	}
	n := req.N
	if n <= 0 {
		n = 1
	}

	// Enhance prompt with quality aesthetics keywords if basic
	promptText := strings.TrimSpace(req.Prompt)
	enhancedPrompt := promptText + ", masterpiece, best quality, ultra detailed, 8k resolution, cinematic lighting, sharp focus, highly realistic"

	payloadMap := map[string]interface{}{
		"model":           model,
		"prompt":          enhancedPrompt,
		"width":           width,
		"height":          height,
		"steps":           steps,
		"n":               n,
		"response_format": "url",
		"negative_prompt": "ugly, deformed, disfigured, poor details, bad anatomy, bad hands, missing fingers, extra limbs, blurry, pixelated, watermark, text, signature, low quality, bad proportions, unnatural, distorted faces, weird eyes",
	}

	jsonBytes, err := json.Marshal(payloadMap)
	if err != nil {
		return nil, fmt.Errorf("failed to encode payload: %w", err)
	}

	httpReq, err := http.NewRequestWithContext(ctx, "POST", "https://api.together.xyz/v1/images/generations", bytes.NewBuffer(jsonBytes))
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
		return nil, fmt.Errorf("failed to read response body: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		var errResp domain.TogetherImageAPIResponse
		if err := json.Unmarshal(bodyBytes, &errResp); err == nil && errResp.Error != nil {
			return nil, fmt.Errorf("together AI error (%d): %s", resp.StatusCode, errResp.Error.Message)
		}
		return nil, fmt.Errorf("together AI error (%d): %s", resp.StatusCode, string(bodyBytes))
	}

	var apiResp domain.TogetherImageAPIResponse
	if err := json.Unmarshal(bodyBytes, &apiResp); err != nil {
		return nil, fmt.Errorf("failed to parse response JSON: %w", err)
	}

	if len(apiResp.Data) == 0 || apiResp.Data[0].URL == "" {
		return nil, fmt.Errorf("no image URL returned in response")
	}

	imageID := uuid.New().String()
	now := time.Now()

	// Save to database
	image := &domain.Image{
		ID:        imageID,
		UserID:    userID,
		Prompt:    promptText,
		Model:     apiResp.Model,
		ImageURL:  apiResp.Data[0].URL,
		Width:     width,
		Height:    height,
		Steps:     steps,
		Status:    "completed",
		CreatedAt: now,
	}

	if err := s.repo.Create(image); err != nil {
		// Log error but don't fail the request
		fmt.Printf("Failed to save image to database: %v\n", err)
	}

	return &domain.ImageGenResponse{
		ID:        imageID,
		Model:     apiResp.Model,
		ImageURL:  apiResp.Data[0].URL,
		Prompt:    promptText,
		Status:    "completed",
		CreatedAt: now,
	}, nil
}

func (s *ImageService) ListImages(userID string, limit, offset int) ([]*domain.Image, error) {
	return s.repo.GetByUserID(userID, limit, offset)
}

func (s *ImageService) GetImage(userID, imageID string) (*domain.Image, error) {
	image, err := s.repo.GetByID(imageID)
	if err != nil {
		return nil, err
	}
	if image.UserID != userID {
		return nil, errors.New("unauthorized: image belongs to another user")
	}
	return image, nil
}

func (s *ImageService) DeleteImage(userID, imageID string) error {
	image, err := s.repo.GetByID(imageID)
	if err != nil {
		return err
	}
	if image.UserID != userID {
		return errors.New("unauthorized: image belongs to another user")
	}
	return s.repo.Delete(imageID)
}