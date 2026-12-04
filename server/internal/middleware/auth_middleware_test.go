package middleware

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"chatai-backend/internal/config"

	"github.com/gin-gonic/gin"
)

func TestAuthMiddlewareAcceptsLocalTokens(t *testing.T) {
	gin.SetMode(gin.TestMode)
	cfg := &config.Config{JWTSecret: "test-secret"}

	cases := []struct {
		name   string
		token  string
		status int
	}{
		// New app builds store "local_token_<ms>".
		{"local_token prefix", "local_token_1796368147701", http.StatusOK},
		// Tokens already persisted by older builds must keep working.
		{"legacy token prefix", "token_1796368147701", http.StatusOK},
		{"bare reject", "abc", http.StatusUnauthorized},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			router := gin.New()
			router.Use(AuthMiddleware(cfg))
			router.GET("/probe", func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"userId": c.GetString("userId")})
			})

			req := httptest.NewRequest(http.MethodGet, "/probe?userId=user@example.com", nil)
			req.Header.Set("Authorization", "Bearer "+tc.token)
			rec := httptest.NewRecorder()
			router.ServeHTTP(rec, req)

			if rec.Code != tc.status {
				t.Fatalf("token %q: expected status %d, got %d (%s)",
					tc.token, tc.status, rec.Code, rec.Body.String())
			}
		})
	}
}

// The email claim is what profile handlers key on, so an email-shaped userId
// must be exposed as "email".
func TestAuthMiddlewareExposesEmailForEmailIdentity(t *testing.T) {
	gin.SetMode(gin.TestMode)
	cfg := &config.Config{JWTSecret: "test-secret"}

	router := gin.New()
	router.Use(AuthMiddleware(cfg))
	router.GET("/probe", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"email": c.GetString("email")})
	})

	req := httptest.NewRequest(http.MethodGet, "/probe?userId=user%40example.com", nil)
	req.Header.Set("Authorization", "Bearer local_token_1")
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
	if body := rec.Body.String(); body != `{"email":"user@example.com"}` {
		t.Fatalf("expected email claim to be set, got %s", body)
	}
}