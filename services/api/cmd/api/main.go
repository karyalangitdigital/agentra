package main

import (
	"context"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"agentra/services/api/internal/config"
	"agentra/services/api/internal/repository"
	"agentra/services/api/internal/services"
	"agentra/services/api/internal/transport"

	"go.uber.org/zap"
)

func main() {
	// 1. Load Configurations
	cfg := config.LoadConfig()

	// 2. Initialize Logger
	logger, _ := zap.NewProduction()
	defer logger.Sync()

	// 3. Initialize Repositories
	userRepo := repository.NewScyllaUserRepository(cfg.ScyllaHosts, cfg.ScyllaKeyspace)
	sessionRepo := repository.NewScyllaSessionRepository(cfg.ScyllaHosts, cfg.ScyllaKeyspace)
	imageRepo := repository.NewScyllaImageRepository(cfg.ScyllaHosts, cfg.ScyllaKeyspace)
	musicRepo := repository.NewScyllaMusicRepository(cfg.ScyllaHosts, cfg.ScyllaKeyspace)
	refreshTokenRepo := repository.NewRedisRefreshTokenRepository(cfg.RedisAddr, cfg.RedisPassword, cfg.RedisDB)

	// 4. Initialize Services
	authService := services.NewAuthService(cfg, userRepo, refreshTokenRepo)
	chatService := services.NewChatService(cfg, sessionRepo, authService)
	imageService := services.NewImageService(cfg, imageRepo, authService)
	musicService := services.NewMusicService(cfg, musicRepo, authService)

	// 5. Setup HTTP Router
	routerCfg := &transport.RouterConfig{
		Cfg:         cfg,
		AuthService: authService,
		ChatService: chatService,
		ImageService: imageService,
		MusicService: musicService,
		Logger:      logger,
	}
	router := transport.NewRouter(routerCfg)

	// 6. Start HTTP Server
	srv := &http.Server{
		Addr:         ":" + cfg.Port,
		Handler:      router,
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 15 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	go func() {
		log.Printf("🚀 Server starting on port %s (Gin mode: %s)", cfg.Port, cfg.GinMode)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatalf("❌ Server failed: %v", err)
		}
	}()

	// 7. Graceful Shutdown
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit
	log.Println("🛑 Shutting down server...")

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := srv.Shutdown(ctx); err != nil {
		log.Fatalf("❌ Server forced to shutdown: %v", err)
	}

	log.Println("✅ Server exited gracefully")
}