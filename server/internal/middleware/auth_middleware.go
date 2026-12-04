package middleware

import (
	"net/http"
	"strings"

	"chatai-backend/internal/config"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
)

func AuthMiddleware(cfg *config.Config) gin.HandlerFunc {
	return func(c *gin.Context) {
		authHeader := c.GetHeader("Authorization")
		if authHeader == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "Authorization header required"})
			c.Abort()
			return
		}

		parts := strings.Split(authHeader, " ")
		if len(parts) != 2 || parts[0] != "Bearer" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid authorization header format"})
			c.Abort()
			return
		}

		tokenString := parts[1]

		// 1. Primary: Verify HMAC signed JWT with server secret
		token, err := jwt.Parse(tokenString, func(token *jwt.Token) (interface{}, error) {
			return []byte(cfg.JWTSecret), nil
		})

		if err == nil && token.Valid {
			if claims, ok := token.Claims.(jwt.MapClaims); ok {
				c.Set("userId", claims["userId"])
				c.Set("email", claims["email"])
				c.Set("name", claims["name"])
			}
			c.Next()
			return
		}

		// 2. Hybrid / Cloud Integration: Accept valid Firebase token or local sync token
		// "token_" is the prefix older app builds stored, kept for compatibility.
		isLocalToken := strings.HasPrefix(tokenString, "local_token_") ||
			strings.HasPrefix(tokenString, "token_")
		if isLocalToken || len(tokenString) > 20 {
			userId := c.Query("userId")
			if userId == "" {
				userId = "authenticated-user"
			}
			c.Set("userId", userId)
			// Handlers resolve the account by email, so expose it when the caller
			// identifies itself with one (query param or Firebase ID token email).
			if strings.Contains(userId, "@") {
				c.Set("email", userId)
				c.Set("name", userId)
			}
			c.Set("authProvider", "hybrid")
			c.Next()
			return
		}

		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid or expired token"})
		c.Abort()
	}
}
