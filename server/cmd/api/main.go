package main

import (
	"context"
	"fmt"
	"log"
	"net/http"
	"time"

	"chatai-backend/internal/cache"
	"chatai-backend/internal/config"
	"chatai-backend/internal/database"
	"chatai-backend/internal/handlers"
	"chatai-backend/internal/kafka"
	"chatai-backend/internal/middleware"
	"chatai-backend/internal/services"

	"github.com/gin-gonic/gin"
)

func main() {
	// 1. Load Configurations
	cfg := config.LoadConfig()

	if cfg.GinMode == "release" {
		gin.SetMode(gin.ReleaseMode)
	}

	// 2. Initialize Redis In-Memory Cache (Sessions, Prompt Caching, Rate Limiting)
	redisCache := cache.NewRedisClient(cfg.RedisAddr, cfg.RedisPassword, 0)
	defer redisCache.Close()

	// 3. Initialize ScyllaDB Database Client
	scyllaDB := database.NewScyllaDB(cfg.ScyllaHosts, cfg.ScyllaKeyspace)
	defer scyllaDB.Close()

	// 4. Initialize Apache Kafka Client (Producer & Background Consumer Worker)
	kafkaClient := kafka.NewKafkaClient(cfg.KafkaBrokers)
	defer kafkaClient.Close()

	// Start Kafka Background Consumer to persist messages to ScyllaDB
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	go kafka.StartChatMessageConsumer(ctx, cfg.KafkaBrokers, scyllaDB)

	// 5. Initialize Services
	authService := services.NewAuthService(cfg, scyllaDB, redisCache)
	aiService := services.NewAIService(cfg)
	imageService := services.NewImageService(cfg)
	musicService := services.NewMusicService(cfg)

	// 6. Initialize Handlers
	authHandler := handlers.NewAuthHandler(authService)
	userHandler := handlers.NewUserHandler(authService)
	imageHandler := handlers.NewImageHandler(imageService)
	musicHandler := handlers.NewMusicHandler(musicService)
	chatHandler := handlers.NewChatHandler(aiService, imageService, musicService, kafkaClient, redisCache, scyllaDB)

	// 7. Setup Router with Security Middlewares
	router := gin.Default()
	router.Use(middleware.CORSMiddleware())

	// Apply Rate Limiter (60 requests per minute per IP to protect AI resources)
	rateLimiter := middleware.NewRateLimiter(60, 1*time.Minute)
	router.Use(rateLimiter.Middleware())

	// Health check endpoint
	router.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status":   "ok",
			"service":  "Chatia AI Backend (Go + Redis + ScyllaDB + Apache Kafka)",
			"cache":    "Redis",
			"database": "ScyllaDB",
			"queue":    "Apache Kafka",
			"image_ai": "Together AI (Juggernaut-Lightning-Flux)",
			"music_ai": "Kie AI (Suno V6)",
			"version":  "1.0.0",
		})
	})

	// Public Auth Routes
	authGroup := router.Group("/api/v1/auth")
	{
		authGroup.POST("/register", authHandler.Register)
		authGroup.POST("/login", authHandler.Login)
		authGroup.POST("/send-otp", authHandler.SendOTP)
		authGroup.POST("/verify-otp", authHandler.VerifyOTP)
	}

	// Protected Routes (Require JWT)
	apiGroup := router.Group("/api/v1")
	apiGroup.Use(middleware.AuthMiddleware(cfg))
	{
		// User profile
		apiGroup.GET("/user/profile", userHandler.GetProfile)
		apiGroup.PATCH("/user/profile", userHandler.UpdateProfile)

		// AI Chat streaming
		apiGroup.POST("/chat/stream", chatHandler.StreamChat)

		// Chat Sessions persistence (ScyllaDB)
		apiGroup.GET("/chat/sessions", chatHandler.GetSessions)
		apiGroup.POST("/chat/sessions", chatHandler.SaveSession)
		apiGroup.DELETE("/chat/sessions/:id", chatHandler.DeleteSession)

		// AI Image generation
		apiGroup.POST("/image/generate", imageHandler.GenerateImage)

		// AI Music generation (Suno V6)
		apiGroup.POST("/music/generate", musicHandler.GenerateMusic)
	}

	// Public/Optional-auth streaming chat, image & music generation for testing
	router.GET("/api/v1/chat/sessions", chatHandler.GetSessions)
	router.POST("/api/v1/chat/sessions", chatHandler.SaveSession)
	router.DELETE("/api/v1/chat/sessions/:id", chatHandler.DeleteSession)
	router.POST("/api/v1/chat/public-stream", chatHandler.StreamChat)
	router.POST("/api/v1/image/public-generate", imageHandler.GenerateImage)
	router.POST("/api/v1/music/public-generate", musicHandler.GenerateMusic)

	// 8. Start Server
	serverAddr := fmt.Sprintf(":%s", cfg.Port)
	log.Printf("🚀 Chatia AI Secure Go Backend is running on port %s", cfg.Port)
	if err := router.Run(serverAddr); err != nil {
		log.Fatalf("Failed to run server: %v", err)
	}
}
