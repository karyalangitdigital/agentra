package http

import (
	"log"
	"net/http"
	"time"

	"agentra/services/api/internal/config"
	"agentra/services/api/internal/services"

	"github.com/gin-gonic/gin"
	"go.uber.org/zap"
)

// RouterConfig holds dependencies for the HTTP router
type RouterConfig struct {
	Cfg            *config.Config
	AuthService    *services.AuthService
	ChatService    *services.ChatService
	ImageService   *services.ImageService
	MusicService   *services.MusicService
	Logger         *zap.Logger
}

// NewHTTPRouter creates and configures the Gin engine with all routes
func NewHTTPRouter(cfg *RouterConfig) *gin.Engine {
	if cfg.Cfg.GinMode == "release" {
		gin.SetMode(gin.ReleaseMode)
	}

	r := gin.New()

	// Middleware
	r.Use(gin.Recovery())
	r.Use(RequestIDMiddleware())
	r.Use(LoggingMiddleware(cfg.Logger))
	r.Use(CORSMiddleware())
	r.Use(RateLimitMiddleware(cfg.Cfg))

	// Health checks (no auth)
	r.GET("/healthz", HealthCheckHandler(cfg.Cfg))
	r.GET("/readyz", ReadinessCheckHandler(cfg.AuthService))

	// API v1
	v1 := r.Group("/api/v1")
	{
		// Auth routes (public) - with stricter rate limiting
		authLimiter := AuthRateLimiterMiddleware()
		authGroup := v1.Group("/auth")
		authGroup.Use(authLimiter)
		{
			authGroup.POST("/register", RegisterHandler(cfg.AuthService))
			authGroup.POST("/login", LoginHandler(cfg.AuthService))
			authGroup.POST("/refresh", RefreshHandler(cfg.AuthService))
			authGroup.POST("/logout", AuthMiddleware(cfg.AuthService), LogoutHandler(cfg.AuthService))
			authGroup.GET("/me", AuthMiddleware(cfg.AuthService), MeHandler(cfg.AuthService))
			authGroup.POST("/send-otp", SendOTPHandler(cfg.AuthService))
			authGroup.POST("/verify-otp", VerifyOTPHandler(cfg.AuthService))
			authGroup.PUT("/profile", AuthMiddleware(cfg.AuthService), UpdateProfileHandler(cfg.AuthService))
		}

		// Protected routes (require auth)
		protected := v1.Group("")
		protected.Use(AuthMiddleware(cfg.AuthService))
		{
			// Chat routes
			protected.POST("/chat/stream", ChatStreamHandler(cfg.ChatService))
			protected.POST("/chat", ChatHandler(cfg.ChatService))
			protected.GET("/chat/sessions", ListSessionsHandler(cfg.ChatService))
			protected.GET("/chat/sessions/:id", GetSessionHandler(cfg.ChatService))
			protected.DELETE("/chat/sessions/:id", DeleteSessionHandler(cfg.ChatService))
			protected.POST("/chat/sessions/:id/messages", AddMessageHandler(cfg.ChatService))

			// Image generation
			protected.POST("/images/generate", GenerateImageHandler(cfg.ImageService))
			protected.GET("/images", ListImagesHandler(cfg.ImageService))
			protected.GET("/images/:id", GetImageHandler(cfg.ImageService))
			protected.DELETE("/images/:id", DeleteImageHandler(cfg.ImageService))

			// Music generation
			protected.POST("/music/generate", GenerateMusicHandler(cfg.MusicService))
			protected.GET("/music", ListMusicHandler(cfg.MusicService))
			protected.GET("/music/:id", GetMusicHandler(cfg.MusicService))
			protected.DELETE("/music/:id", DeleteMusicHandler(cfg.MusicService))
		}
	}

	// 404 handler
	r.NoRoute(func(c *gin.Context) {
		c.JSON(http.StatusNotFound, gin.H{
			"code":    "NOT_FOUND",
			"message": "Endpoint not found",
		})
	})

	log.Println("🚀 HTTP router configured with all routes")
	return r
}

// RequestIDMiddleware adds a unique request ID to each request
func RequestIDMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		requestID := c.GetHeader("X-Request-ID")
		if requestID == "" {
			requestID = generateRequestID()
		}
		c.Set("request_id", requestID)
		c.Header("X-Request-ID", requestID)
		c.Next()
	}
}

// LoggingMiddleware logs request/response details
func LoggingMiddleware(logger *zap.Logger) gin.HandlerFunc {
	return func(c *gin.Context) {
		start := time.Now()
		path := c.Request.URL.Path
		raw := c.Request.URL.RawQuery

		c.Next()

		latency := time.Since(start)
		clientIP := c.ClientIP()
		method := c.Request.Method
		statusCode := c.Writer.Status()
		requestID := c.GetString("request_id")

		if logger != nil {
			logger.Info("HTTP request",
				zap.String("request_id", requestID),
				zap.String("method", method),
				zap.String("path", path),
				zap.String("query", raw),
				zap.String("client_ip", clientIP),
				zap.Int("status", statusCode),
				zap.Duration("latency", latency),
			)
		} else {
			log.Printf("[%s] %s %s %d %v", requestID, method, path, statusCode, latency)
		}
	}
}

// CORSMiddleware handles CORS
func CORSMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		origin := c.Request.Header.Get("Origin")
		allowedOrigins := map[string]bool{
			"http://localhost:3000":  true,
			"http://localhost:5173":  true,
			"http://localhost:8080":  true,
			"http://127.0.0.1:3000":  true,
			"http://127.0.0.1:5173":  true,
			"http://127.0.0.1:8080":  true,
			"http://127.0.0.1:8081":  true,
		}
		if allowedOrigins[origin] {
			c.Header("Access-Control-Allow-Origin", origin)
		} else {
			c.Header("Access-Control-Allow-Origin", "*")
		}
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Origin, Content-Type, Authorization, X-Request-ID")
		c.Header("Access-Control-Allow-Credentials", "true")
		c.Header("Access-Control-Max-Age", "86400")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}

// RateLimitMiddleware applies rate limiting
func RateLimitMiddleware(cfg *config.Config) gin.HandlerFunc {
	// Placeholder - actual implementation would use Redis
	return func(c *gin.Context) {
		c.Next()
	}
}

// AuthRateLimiterMiddleware applies stricter rate limiting for auth endpoints
func AuthRateLimiterMiddleware() gin.HandlerFunc {
	// 5 requests per minute per IP for auth endpoints
	limiter := NewRateLimiter(5, 1*time.Minute)
	return limiter.Middleware()
}

// AuthMiddleware validates JWT and sets user in context
func AuthMiddleware(authService *services.AuthService) gin.HandlerFunc {
	return func(c *gin.Context) {
		authHeader := c.GetHeader("Authorization")
		if authHeader == "" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{
				"code":    "UNAUTHORIZED",
				"message": "Missing authorization header",
			})
			return
		}

		const bearerPrefix = "Bearer "
		if len(authHeader) < len(bearerPrefix) || authHeader[:len(bearerPrefix)] != bearerPrefix {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{
				"code":    "UNAUTHORIZED",
				"message": "Invalid authorization header format",
			})
			return
		}

		token := authHeader[len(bearerPrefix):]
		userID, err := authService.ValidateAccessToken(token)
		if err != nil {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{
				"code":    "UNAUTHORIZED",
				"message": "Invalid or expired token",
			})
			return
		}

		c.Set("user_id", userID)
		c.Next()
	}
}

func generateRequestID() string {
	return time.Now().Format("20060102150405") + "-" + randomString(8)
}

func randomString(n int) string {
	const letters = "abcdefghijklmnopqrstuvwxyz0123456789"
	b := make([]byte, n)
	for i := range b {
		b[i] = letters[time.Now().UnixNano()%int64(len(letters))]
		time.Sleep(time.Nanosecond)
	}
	return string(b)
}