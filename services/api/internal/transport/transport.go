package transport

// This file provides a unified transport package interface
// The actual HTTP implementation is in the http subpackage

import (
	"agentra/services/api/internal/transport/http"

	"github.com/gin-gonic/gin"
)

// RouterConfig holds dependencies for the HTTP router
type RouterConfig = http.RouterConfig

// NewRouter creates and configures the Gin engine with all routes
func NewRouter(cfg *RouterConfig) *gin.Engine {
	return http.NewHTTPRouter(cfg)
}