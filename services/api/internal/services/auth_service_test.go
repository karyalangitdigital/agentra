package services

import (
	"testing"

	"agentra/services/api/internal/cache"
	"agentra/services/api/internal/config"
	"agentra/services/api/internal/domain"
	"agentra/services/api/internal/repository"
)

func newTestAuthService() *AuthService {
	cfg := &config.Config{
		JWTSecret:                  "test-secret",
		JWTAccessExpirationMinutes: 60,
		DefaultAIModel:             "test-model",
	}
	db := repository.NewScyllaUserRepository([]string{"127.0.0.1:1"}, "chatai")
	c := cache.NewRedisClient("127.0.0.1:1", "", 0)
	return NewAuthService(cfg, db, c)
}

// The cached user profile omits PasswordHash, so login must verify against the
// database record instead of the cache.
func TestLoginVerifiesAgainstDatabaseNotCache(t *testing.T) {
	svc := newTestAuthService()

	res, err := svc.Login(domain.LoginRequest{
		Email:    "enricoo@gmail.com",
		Password: "password123",
	})
	if err != nil {
		t.Fatalf("login with seeded credentials failed: %v", err)
	}
	if res.AccessToken == "" {
		t.Fatal("expected a JWT token")
	}

	if _, err := svc.Login(domain.LoginRequest{
		Email:    "enricoo@gmail.com",
		Password: "wrong-password",
	}); err == nil {
		t.Fatal("expected wrong password to be rejected")
	}
}
