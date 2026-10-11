package services

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"

	"chatai-backend/internal/config"
	"chatai-backend/internal/models"
)

type AIService struct {
	cfg        *config.Config
	httpClient *http.Client
}

func NewAIService(cfg *config.Config) *AIService {
	return &AIService{
		cfg: cfg,
		httpClient: &http.Client{
			Timeout: 120 * time.Second,
		},
	}
}

// StreamChat calls the AI provider and yields tokens/chunks via channel
func (s *AIService) StreamChat(ctx context.Context, req models.ChatRequest, apiKey string, chunkChan chan<- string, errChan chan<- error) {
	defer close(chunkChan)
	defer close(errChan)

	model := req.Model
	if model == "" {
		model = s.cfg.DefaultAIModel
	}

	key := apiKey
	if key == "" {
		key = s.cfg.DeepInfraAPIKey
	}

	// Prepare messages
	var openAIMessages []models.OpenAIMessage
	// Add system prompt
	openAIMessages = append(openAIMessages, models.OpenAIMessage{
		Role:    "system",
		Content: "You are Chatia AI, an intelligent, helpful, and concise AI assistant with high empathy and technical accuracy. Respond in the same language as the user query.",
	})

	for _, m := range req.Messages {
		openAIMessages = append(openAIMessages, models.OpenAIMessage{
			Role:    m.Role,
			Content: m.Content,
		})
	}

	payload := models.OpenAIRequest{
		Model:       model,
		Messages:    openAIMessages,
		Stream:      true,
		Temperature: 0.7,
	}

	jsonBytes, err := json.Marshal(payload)
	if err != nil {
		errChan <- fmt.Errorf("failed to marshal request: %w", err)
		return
	}

	httpReq, err := http.NewRequestWithContext(ctx, "POST", s.cfg.AIBaseURL+"/chat/completions", bytes.NewBuffer(jsonBytes))
	if err != nil {
		errChan <- fmt.Errorf("failed to create http request: %w", err)
		return
	}

	httpReq.Header.Set("Content-Type", "application/json")
	if key != "" {
		httpReq.Header.Set("Authorization", "Bearer "+key)
	}

	resp, err := s.httpClient.Do(httpReq)
	if err != nil {
		// Fallback simulated response if offline or no key configured
		s.streamSimulatedResponse(ctx, req, chunkChan)
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(resp.Body)
		if strings.Contains(string(body), "unauthorized") || key == "" {
			s.streamSimulatedResponse(ctx, req, chunkChan)
			return
		}
		errChan <- fmt.Errorf("AI API error (status %d): %s", resp.StatusCode, string(body))
		return
	}

	reader := bufio.NewReader(resp.Body)
	for {
		select {
		case <-ctx.Done():
			return
		default:
		}

		line, err := reader.ReadString('\n')
		if err != nil {
			if err == io.EOF {
				break
			}
			errChan <- err
			return
		}

		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, ":") {
			continue
		}

		if strings.HasPrefix(line, "data: ") {
			data := strings.TrimPrefix(line, "data: ")
			if data == "[DONE]" {
				break
			}

			var chunk models.OpenAIStreamChunk
			if err := json.Unmarshal([]byte(data), &chunk); err == nil {
				if len(chunk.Choices) > 0 {
					delta := chunk.Choices[0].Delta.Content
					if delta != "" {
						chunkChan <- delta
					}
				}
			}
		}
	}
}

// Fallback intelligent simulated streaming response
func (s *AIService) streamSimulatedResponse(ctx context.Context, req models.ChatRequest, chunkChan chan<- string) {
	lastMsg := ""
	if len(req.Messages) > 0 {
		lastMsg = req.Messages[len(req.Messages)-1].Content
	}

	reply := fmt.Sprintf("Halo! Terima kasih atas pertanyaannya mengenai \"%s\". Saya adalah Chatia AI yang berjalan di backend Golang. Bagaimana saya bisa membantu Anda lebih lanjut hari ini?", lastMsg)

	words := strings.Split(reply, " ")
	for _, word := range words {
		select {
		case <-ctx.Done():
			return
		default:
			chunkChan <- word + " "
			time.Sleep(45 * time.Millisecond)
		}
	}
}
