package handlers

import (
	"context"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"strings"
	"time"

	"chatai-backend/internal/cache"
	"chatai-backend/internal/database"
	"chatai-backend/internal/kafka"
	"chatai-backend/internal/models"
	"chatai-backend/internal/services"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type ChatHandler struct {
	aiService    *services.AIService
	imageService *services.ImageService
	musicService *services.MusicService
	kafkaClient  *kafka.KafkaClient
	redisCache   *cache.RedisClient
	db           *database.ScyllaDB
}

func NewChatHandler(aiService *services.AIService, imageService *services.ImageService, musicService *services.MusicService, kafkaClient *kafka.KafkaClient, redisCache *cache.RedisClient, db *database.ScyllaDB) *ChatHandler {
	return &ChatHandler{
		aiService:    aiService,
		imageService: imageService,
		musicService: musicService,
		kafkaClient:  kafkaClient,
		redisCache:   redisCache,
		db:           db,
	}
}

// StreamChat handles real-time SSE streaming for AI chat completions with Redis Prompt Caching & Kafka Event Ingestion
func (h *ChatHandler) StreamChat(c *gin.Context) {
	var req models.ChatRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	sessionID := req.SessionID
	if sessionID == "" {
		sessionID = uuid.New().String()
	}

	// 1. Asynchronously send user's last message to Kafka
	var lastUserPrompt string
	if len(req.Messages) > 0 {
		lastMsg := req.Messages[len(req.Messages)-1]
		if lastMsg.Role == "user" {
			lastUserPrompt = lastMsg.Content
			lastMsg.SessionID = sessionID
			if lastMsg.ID == "" {
				lastMsg.ID = uuid.New().String()
			}
			lastMsg.Timestamp = time.Now()
			_ = h.kafkaClient.PublishChatMessage(context.Background(), lastMsg)
		}
	}

	// Set SSE Headers
	c.Header("Content-Type", "text/event-stream")
	c.Header("Cache-Control", "no-cache")
	c.Header("Connection", "keep-alive")
	c.Header("Transfer-Encoding", "chunked")
	c.Header("X-Accel-Buffering", "no")

	// 2. Check if the prompt is an Image Generation Intent
	if h.imageService != nil && lastUserPrompt != "" {
		if isImage, visualPrompt := h.imageService.IsImageIntent(lastUserPrompt); isImage {
			h.streamImageGeneration(c, sessionID, lastUserPrompt, visualPrompt)
			return
		}
	}

	// 3. Check if the prompt is a Music Generation Intent
	if h.musicService != nil && lastUserPrompt != "" {
		if isMusic, musicPrompt, isInstrumental := h.musicService.IsMusicIntent(lastUserPrompt); isMusic {
			h.streamMusicGeneration(c, sessionID, lastUserPrompt, musicPrompt, isInstrumental)
			return
		}
	}

	// 2. Check Redis Semantic Cache (Cost Saver / Instant $0 Response)
	if lastUserPrompt != "" {
		if cachedReply, found := h.redisCache.GetCachedAIResponse(c.Request.Context(), lastUserPrompt, req.Model); found {
			// Stream cached response instantly with natural typing effect
			words := strings.Split(cachedReply, " ")
			for _, w := range words {
				fmt.Fprintf(c.Writer, "data: %s\n\n", strings.ReplaceAll(w+" ", "\n", "\\n"))
				c.Writer.Flush()
				time.Sleep(8 * time.Millisecond)
			}
			c.SSEvent("done", "[DONE]")

			// Record message to Kafka / DB
			assistantMsg := models.ChatMessage{
				ID:        uuid.New().String(),
				SessionID: sessionID,
				Role:      "assistant",
				Content:   cachedReply,
				Timestamp: time.Now(),
			}
			_ = h.kafkaClient.PublishChatMessage(context.Background(), assistantMsg)
			return
		}
	}

	apiKey := c.GetHeader("X-AI-API-Key")
	chunkChan := make(chan string, 100)
	errChan := make(chan error, 1)

	ctx := c.Request.Context()
	go h.aiService.StreamChat(ctx, req, apiKey, chunkChan, errChan)

	var fullAssistantReply strings.Builder

	c.Stream(func(w io.Writer) bool {
		select {
		case <-ctx.Done():
			return false
		case err, ok := <-errChan:
			if ok && err != nil {
				c.SSEvent("error", gin.H{"error": err.Error()})
				return false
			}
			errChan = nil
		case chunk, ok := <-chunkChan:
			if !ok {
				c.SSEvent("done", "[DONE]")

				replyContent := fullAssistantReply.String()
				if replyContent != "" {
					// 3. Save to Redis Semantic Cache (24 Hour TTL)
					if lastUserPrompt != "" {
						h.redisCache.SetCachedAIResponse(context.Background(), lastUserPrompt, req.Model, replyContent, 24*time.Hour)
					}

					// 4. Publish assistant reply to Kafka
					assistantMsg := models.ChatMessage{
						ID:        uuid.New().String(),
						SessionID: sessionID,
						Role:      "assistant",
						Content:   replyContent,
						Timestamp: time.Now(),
					}
					_ = h.kafkaClient.PublishChatMessage(context.Background(), assistantMsg)
				}
				return false
			}

			fullAssistantReply.WriteString(chunk)
			fmt.Fprintf(w, "data: %s\n\n", strings.ReplaceAll(chunk, "\n", "\\n"))
			return true
		}
		return true
	})
}

// streamImageGeneration handles streaming progress while generating an image with Together AI
func (h *ChatHandler) streamImageGeneration(c *gin.Context, sessionID, originalPrompt, visualPrompt string) {
	// Stream status message
	statusMsg := "Sedang membuat gambar untuk Anda..."
	fmt.Fprintf(c.Writer, "data: %s\n\n", statusMsg)
	c.Writer.Flush()

	imgResp, err := h.imageService.GenerateImage(c.Request.Context(), models.ImageGenRequest{
		Prompt: visualPrompt,
		Steps:  4,
		Width:  1024,
		Height: 1024,
	}, "")

	if err != nil {
		errReply := fmt.Sprintf("\n\nMaaf, gagal membuat gambar: %s", err.Error())
		fmt.Fprintf(c.Writer, "data: %s\n\n", errReply)
		c.Writer.Flush()
		c.SSEvent("done", "[DONE]")
		return
	}

	// Output clean markdown with image syntax
	finalMarkdown := fmt.Sprintf("\n\n![%s](%s)\n\nBerikut hasil gambar untuk **\"%s\"**.", visualPrompt, imgResp.ImageURL, visualPrompt)
	
	// Stream chunk by chunk for smooth animation
	fmt.Fprintf(c.Writer, "data: %s\n\n", strings.ReplaceAll(finalMarkdown, "\n", "\\n"))
	c.Writer.Flush()

	// Kafka persistence
	assistantMsg := models.ChatMessage{
		ID:        uuid.New().String(),
		SessionID: sessionID,
		Role:      "assistant",
		Content:   finalMarkdown,
		Timestamp: time.Now(),
	}
	_ = h.kafkaClient.PublishChatMessage(context.Background(), assistantMsg)

	c.SSEvent("done", "[DONE]")
}

// streamMusicGeneration handles streaming progress while generating a song with Suno V6 via Kie AI
func (h *ChatHandler) streamMusicGeneration(c *gin.Context, sessionID, originalPrompt, musicPrompt string, isInstrumental bool) {
	// Stream status message
	statusMsg := "Sedang menciptakan komposisi musik untuk Anda..."
	fmt.Fprintf(c.Writer, "data: %s\n\n", statusMsg)
	c.Writer.Flush()

	musicResp, err := h.musicService.GenerateMusic(c.Request.Context(), models.MusicGenRequest{
		Prompt:       musicPrompt,
		Instrumental: isInstrumental,
		CustomMode:   false,
		Model:        "V6",
	}, "")

	if err != nil {
		errReply := fmt.Sprintf("\n\nMaaf, gagal menciptakan musik: %s", err.Error())
		fmt.Fprintf(c.Writer, "data: %s\n\n", errReply)
		c.Writer.Flush()
		c.SSEvent("done", "[DONE]")
		return
	}

	if len(musicResp.Tracks) == 0 {
		errReply := "\n\nMaaf, tidak ada trek musik yang dihasilkan. Silakan coba kembali."
		fmt.Fprintf(c.Writer, "data: %s\n\n", errReply)
		c.Writer.Flush()
		c.SSEvent("done", "[DONE]")
		return
	}

	track := musicResp.Tracks[0]
	trackTitle := track.Title
	if trackTitle == "" {
		trackTitle = musicPrompt
	}

	// Output clean markdown with audio player metadata and structured original lyrics
	var finalMarkdown string
	trackLyrics := strings.TrimSpace(track.Lyrics)
	if trackLyrics != "" {
		structuredLyrics := formatLyricsMarkdown(trackLyrics)
		finalMarkdown = fmt.Sprintf("\n\n![%s](%s)\n\n[audio](%s)\n\n🎵 **%s**\n\n📝 **Lirik Lagu:**\n\n%s", trackTitle, track.ImageURL, track.AudioURL, trackTitle, structuredLyrics)
	} else if track.Tags != "" {
		finalMarkdown = fmt.Sprintf("\n\n![%s](%s)\n\n[audio](%s)\n\n🎵 **%s**\n\n*Genre/Gaya:* %s", trackTitle, track.ImageURL, track.AudioURL, trackTitle, track.Tags)
	} else {
		finalMarkdown = fmt.Sprintf("\n\n![%s](%s)\n\n[audio](%s)\n\n🎵 **%s**", trackTitle, track.ImageURL, track.AudioURL, trackTitle)
	}

	fmt.Fprintf(c.Writer, "data: %s\n\n", strings.ReplaceAll(finalMarkdown, "\n", "\\n"))
	c.Writer.Flush()

	// Kafka persistence
	assistantMsg := models.ChatMessage{
		ID:        uuid.New().String(),
		SessionID: sessionID,
		Role:      "assistant",
		Content:   finalMarkdown,
		Timestamp: time.Now(),
	}
	_ = h.kafkaClient.PublishChatMessage(context.Background(), assistantMsg)

	c.SSEvent("done", "[DONE]")
}

func formatLyricsMarkdown(raw string) string {
	if strings.TrimSpace(raw) == "" {
		return ""
	}
	tagRe := regexp.MustCompile(`(?i)(\[(?:Verse|Chorus|Pre-Chorus|Bridge|Outro|Intro|Reff|Hook|Drop|Interlude|Post-Chorus|Solo|Refrain)[^\]]*\])`)
	lines := strings.Split(raw, "\n")
	var formatted []string
	for _, l := range lines {
		trimmed := strings.TrimSpace(l)
		if trimmed == "" {
			formatted = append(formatted, "")
			continue
		}
		if tagRe.MatchString(trimmed) {
			match := tagRe.FindString(trimmed)
			rest := strings.TrimSpace(strings.Replace(trimmed, match, "", 1))
			formatted = append(formatted, fmt.Sprintf("\n**%s**", match))
			if rest != "" {
				formatted = append(formatted, rest+"  ")
			}
		} else {
			formatted = append(formatted, trimmed+"  ")
		}
	}
	result := strings.Join(formatted, "\n")
	reExtraNewlines := regexp.MustCompile(`\n{3,}`)
	return strings.TrimSpace(reExtraNewlines.ReplaceAllString(result, "\n\n"))
}

// resolveUserID returns the requesting user's identity: explicit query param first,
// then the value put on the context by AuthMiddleware.
func resolveUserID(c *gin.Context) string {
	if userID := c.Query("userId"); userID != "" {
		return userID
	}
	if v, exists := c.Get("userId"); exists {
		if s, ok := v.(string); ok && s != "" {
			return s
		}
	}
	if v, exists := c.Get("email"); exists {
		if s, ok := v.(string); ok && s != "" {
			return s
		}
	}
	return ""
}

// GetSessions retrieves all chat sessions for a user
func (h *ChatHandler) GetSessions(c *gin.Context) {
	userID := resolveUserID(c)
	if userID == "" {
		c.JSON(http.StatusOK, gin.H{"sessions": []models.ChatSession{}})
		return
	}

	sessions, err := h.db.GetUserChatSessions(userID)
	if err != nil || sessions == nil {
		c.JSON(http.StatusOK, gin.H{"sessions": []models.ChatSession{}})
		return
	}
	c.JSON(http.StatusOK, gin.H{"sessions": sessions})
}

// SaveSession saves or updates a chat session for a user
func (h *ChatHandler) SaveSession(c *gin.Context) {
	var session models.ChatSession
	if err := c.ShouldBindJSON(&session); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if session.UserID == "" {
		session.UserID = resolveUserID(c)
	}

	if session.UserID == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "userId is required"})
		return
	}

	if session.LastUpdated.IsZero() {
		session.LastUpdated = time.Now()
	}

	for i := range session.Messages {
		msg := &session.Messages[i]
		if msg.ID == "" {
			msg.ID = uuid.New().String()
		}
		msg.SessionID = session.ID
		if msg.Timestamp.IsZero() {
			msg.Timestamp = session.LastUpdated
		}
		msg.Role = models.NormalizeSender(msg.Role)
		if msg.Role == "" {
			msg.Role = "user"
		}
	}

	if err := h.db.SaveChatSession(session); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"success": true, "session": session})
}

// DeleteSession removes a chat session
func (h *ChatHandler) DeleteSession(c *gin.Context) {
	sessionID := c.Param("id")
	userID := resolveUserID(c)

	if sessionID == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "session id is required"})
		return
	}
	if userID == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "userId is required"})
		return
	}

	if err := h.db.DeleteChatSession(userID, sessionID); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"success": true})
}


