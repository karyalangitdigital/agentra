package services

import (
	"testing"

	"chatai-backend/internal/cache"
	"chatai-backend/internal/config"
	"chatai-backend/internal/database"
	"chatai-backend/internal/models"
)

func newTestAuthService() *AuthService {
	cfg := &config.Config{
		JWTSecret:          "test-secret",
		JWTExpirationHours: 1,
		DefaultAIModel:     "test-model",
	}
	db := database.NewScyllaDB([]string{"127.0.0.1:1"}, "chatai")
	c := cache.NewRedisClient("127.0.0.1:1", "", 0)
	return NewAuthService(cfg, db, c)
}

// The cached user profile omits PasswordHash, so login must verify against the
// database record instead of the cache.
func TestLoginVerifiesAgainstDatabaseNotCache(t *testing.T) {
	svc := newTestAuthService()

	res, err := svc.Login(models.LoginRequest{
		Email:    "enricoo@gmail.com",
		Password: "password123",
	})
	if err != nil {
		t.Fatalf("login with seeded credentials failed: %v", err)
	}
	if res.Token == "" {
		t.Fatal("expected a JWT token")
	}

	if _, err := svc.Login(models.LoginRequest{
		Email:    "enricoo@gmail.com",
		Password: "wrong-password",
	}); err == nil {
		t.Fatal("expected wrong password to be rejected")
	}
}