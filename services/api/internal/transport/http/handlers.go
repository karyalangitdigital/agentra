package http

import (
	"net/http"
	"strings"
	"time"

	"agentra/services/api/internal/config"
	"agentra/services/api/internal/domain"
	"agentra/services/api/internal/services"

	"github.com/gin-gonic/gin"
)

// ----- Auth Handlers -----

func RegisterHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		var req domain.RegisterRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		resp, err := authService.Register(req)
		if err != nil {
			c.JSON(http.StatusConflict, gin.H{"code": "CONFLICT", "message": err.Error()})
			return
		}

		c.JSON(http.StatusCreated, resp)
	}
}

func LoginHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		var req domain.LoginRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		resp, err := authService.Login(req)
		if err != nil {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, resp)
	}
}

func RefreshHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		var req domain.RefreshRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		accessToken, err := authService.RefreshAccessToken(req.RefreshToken)
		if err != nil {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, domain.RefreshResponse{AccessToken: accessToken})
	}
}

func LogoutHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		authHeader := c.GetHeader("Authorization")
		const bearerPrefix = "Bearer "
		var token string
		if len(authHeader) > len(bearerPrefix) && authHeader[:len(bearerPrefix)] == bearerPrefix {
			token = authHeader[len(bearerPrefix):]
		}

		if token != "" {
			_ = authService.Logout(token)
		}

		c.JSON(http.StatusOK, gin.H{"message": "Logged out successfully"})
	}
}

func MeHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		user, err := authService.GetUserByID(userID.(string))
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": "NOT_FOUND", "message": "User not found"})
			return
		}

		c.JSON(http.StatusOK, user)
	}
}

func SendOTPHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		var req struct {
			Email string `json:"email" binding:"required,email"`
		}
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		code, err := authService.SendOTP(req.Email)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, gin.H{"code": code})
	}
}

func VerifyOTPHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		var req struct {
			Email string `json:"email" binding:"required,email"`
			Code  string `json:"code" binding:"required"`
		}
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		valid := authService.VerifyOTP(req.Email, req.Code)
		if !valid {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "INVALID_OTP", "message": "Invalid OTP code"})
			return
		}

		c.JSON(http.StatusOK, gin.H{"valid": true})
	}
}

func UpdateProfileHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		var req domain.UpdateProfileRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		user, err := authService.UpdateProfile(userID.(string), req)
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": "NOT_FOUND", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, user)
	}
}

// ----- Health Check Handlers -----

func HealthCheckHandler(cfg *config.Config) gin.HandlerFunc {
	return func(c *gin.Context) {
		c.JSON(http.StatusOK, domain.HealthResponse{
			Status:    "ok",
			Version:   "1.0.0",
			Timestamp: time.Now().Format(time.RFC3339),
			Services: map[string]string{
				"api":      "healthy",
				"database": "unknown",
				"cache":    "unknown",
				"queue":    "unknown",
			},
		})
	}
}

func ReadinessCheckHandler(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		checks := map[string]string{
			"database": "unknown",
			"cache":    "unknown",
			"queue":    "unknown",
		}
		ready := true

		// Add actual health checks here
		// For now, just return ready
		c.JSON(http.StatusOK, domain.ReadinessResponse{
			Ready:  ready,
			Checks: checks,
		})
	}
}

// ----- Chat Handlers -----

func ChatStreamHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		var req domain.ChatRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		c.Header("Content-Type", "text/event-stream")
		c.Header("Cache-Control", "no-cache")
		c.Header("Connection", "keep-alive")
		c.Header("Access-Control-Allow-Origin", "*")

		flusher, ok := c.Writer.(http.Flusher)
		if !ok {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": "Streaming not supported"})
			return
		}

		chunkChan := make(chan string, 32)
		errChan := make(chan error, 1)

		go func() {
			chatService.StreamChat(c.Request.Context(), req, userID.(string), chunkChan, errChan)
		}()

		for {
			select {
			case chunk, ok := <-chunkChan:
				if !ok {
					c.SSEvent("done", gin.H{"status": "completed"})
					flusher.Flush()
					return
				}
				c.SSEvent("message", gin.H{"content": chunk})
				flusher.Flush()
			case err := <-errChan:
				if err != nil {
					c.SSEvent("error", gin.H{"message": err.Error()})
					flusher.Flush()
					return
				}
			case <-c.Request.Context().Done():
				return
			}
		}
	}
}

func ChatHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		var req domain.ChatRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		// Non-streaming: collect all chunks
		chunkChan := make(chan string, 64)
		errChan := make(chan error, 1)

		go func() {
			chatService.StreamChat(c.Request.Context(), req, userID.(string), chunkChan, errChan)
		}()

		var fullResponse strings.Builder
		for {
			select {
			case chunk, ok := <-chunkChan:
				if !ok {
					c.JSON(http.StatusOK, gin.H{"content": fullResponse.String()})
					return
				}
				fullResponse.WriteString(chunk)
			case err := <-errChan:
				if err != nil {
					c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
					return
				}
			case <-c.Request.Context().Done():
				return
			}
		}
	}
}

func ListSessionsHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		sessions, err := chatService.ListSessions(userID.(string), 20, 0)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, gin.H{"sessions": sessions})
	}
}

func GetSessionHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		sessionID := c.Param("id")
		session, err := chatService.GetSession(userID.(string), sessionID)
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": "NOT_FOUND", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, session)
	}
}

func DeleteSessionHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		sessionID := c.Param("id")
		if err := chatService.DeleteSession(userID.(string), sessionID); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.Status(http.StatusNoContent)
	}
}

func AddMessageHandler(chatService *services.ChatService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		sessionID := c.Param("id")
		var req domain.ChatMessage
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		if err := chatService.AddMessage(userID.(string), sessionID, &req); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.Status(http.StatusCreated)
	}
}

// ----- Image Handlers -----

func GenerateImageHandler(imageService *services.ImageService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		var req domain.ImageGenRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		resp, err := imageService.GenerateImage(c.Request.Context(), req, userID.(string))
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, resp)
	}
}

func ListImagesHandler(imageService *services.ImageService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		images, err := imageService.ListImages(userID.(string), 20, 0)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, gin.H{"images": images})
	}
}

func GetImageHandler(imageService *services.ImageService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		imageID := c.Param("id")
		image, err := imageService.GetImage(userID.(string), imageID)
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": "NOT_FOUND", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, image)
	}
}

func DeleteImageHandler(imageService *services.ImageService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		imageID := c.Param("id")
		if err := imageService.DeleteImage(userID.(string), imageID); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.Status(http.StatusNoContent)
	}
}

// ----- Music Handlers -----

func GenerateMusicHandler(musicService *services.MusicService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		var req domain.MusicGenRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"code": "INVALID_REQUEST", "message": err.Error()})
			return
		}

		resp, err := musicService.GenerateMusic(c.Request.Context(), req, userID.(string))
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, resp)
	}
}

func ListMusicHandler(musicService *services.MusicService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		music, err := musicService.ListMusic(userID.(string), 20, 0)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, gin.H{"music": music})
	}
}

func GetMusicHandler(musicService *services.MusicService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		musicID := c.Param("id")
		music, err := musicService.GetMusic(userID.(string), musicID)
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": "NOT_FOUND", "message": err.Error()})
			return
		}

		c.JSON(http.StatusOK, music)
	}
}

func DeleteMusicHandler(musicService *services.MusicService) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID, exists := c.Get("user_id")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"code": "UNAUTHORIZED", "message": "User not in context"})
			return
		}

		musicID := c.Param("id")
		if err := musicService.DeleteMusic(userID.(string), musicID); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"code": "ERROR", "message": err.Error()})
			return
		}

		c.Status(http.StatusNoContent)
	}
}