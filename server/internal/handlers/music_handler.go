package handlers

import (
	"net/http"

	"chatai-backend/internal/models"
	"chatai-backend/internal/services"

	"github.com/gin-gonic/gin"
)

type MusicHandler struct {
	musicService *services.MusicService
}

func NewMusicHandler(musicService *services.MusicService) *MusicHandler {
	return &MusicHandler{
		musicService: musicService,
	}
}

// GenerateMusic handles direct Suno music generation requests
func (h *MusicHandler) GenerateMusic(c *gin.Context) {
	var req models.MusicGenRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Format prompt musik tidak valid: " + err.Error()})
		return
	}

	apiKey := c.GetHeader("X-Kie-API-Key")
	resp, err := h.musicService.GenerateMusic(c.Request.Context(), req, apiKey)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"error": err.Error(),
		})
		return
	}

	c.JSON(http.StatusOK, resp)
}
