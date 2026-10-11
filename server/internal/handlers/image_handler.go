package handlers

import (
	"net/http"

	"chatai-backend/internal/models"
	"chatai-backend/internal/services"

	"github.com/gin-gonic/gin"
)

type ImageHandler struct {
	imageService *services.ImageService
}

func NewImageHandler(imageService *services.ImageService) *ImageHandler {
	return &ImageHandler{
		imageService: imageService,
	}
}

// GenerateImage handles direct image generation via Together AI
func (h *ImageHandler) GenerateImage(c *gin.Context) {
	var req models.ImageGenRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Format prompt tidak valid: " + err.Error()})
		return
	}

	apiKey := c.GetHeader("X-Together-API-Key")
	resp, err := h.imageService.GenerateImage(c.Request.Context(), req, apiKey)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"error": err.Error(),
		})
		return
	}

	c.JSON(http.StatusOK, resp)
}
