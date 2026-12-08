package repository

import (
	"context"
	"errors"
	"log"
	"sync"
	"time"

	"agentra/services/api/internal/domain"
	"github.com/redis/go-redis/v9"
)

// RedisRefreshTokenRepository implements domain.RefreshTokenRepository using Redis
type RedisRefreshTokenRepository struct {
	client   *redis.Client
	prefix   string
	fallback map[string]*domain.RefreshToken
	mu       sync.RWMutex
	isOnline bool
}

var _ domain.RefreshTokenRepository = (*RedisRefreshTokenRepository)(nil)

func NewRedisRefreshTokenRepository(addr, password string, db int) *RedisRefreshTokenRepository {
	r := &RedisRefreshTokenRepository{
		prefix:   "refresh_token:",
		fallback: make(map[string]*domain.RefreshToken),
		isOnline: false,
	}

	client := redis.NewClient(&redis.Options{
		Addr:         addr,
		Password:     password,
		DB:           db,
		DialTimeout:  5 * time.Second,
		ReadTimeout:  3 * time.Second,
		WriteTimeout: 3 * time.Second,
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := client.Ping(ctx).Err(); err != nil {
		log.Printf("⚠️  [Redis RefreshToken] Could not connect: %v. Using in-memory fallback.", err)
		return r
	}

	r.client = client
	r.isOnline = true
	log.Printf("✅ [Redis RefreshToken] Connected to Redis at %s", addr)
	return r
}

func (r *RedisRefreshTokenRepository) Create(token *domain.RefreshToken) error {
	if token.CreatedAt.IsZero() {
		token.CreatedAt = time.Now()
	}

	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallback[token.TokenHash] = token
		return nil
	}

	ctx := context.Background()
	key := r.prefix + token.TokenHash
	ttl := time.Until(token.ExpiresAt)
	if ttl <= 0 {
		return errors.New("token already expired")
	}

	data := map[string]interface{}{
		"id":           token.ID,
		"user_id":      token.UserID,
		"expires_at":   token.ExpiresAt.Unix(),
		"created_at":   token.CreatedAt.Unix(),
		"revoked":      token.Revoked,
		"reused":       token.Reused,
	}
	return r.client.HSet(ctx, key, data).Err()
}

func (r *RedisRefreshTokenRepository) GetByTokenHash(hash string) (*domain.RefreshToken, error) {
	if !r.isOnline || r.client == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		token, exists := r.fallback[hash]
		if !exists {
			return nil, errors.New("refresh token not found")
		}
		return token, nil
	}

	ctx := context.Background()
	key := r.prefix + hash
	data, err := r.client.HGetAll(ctx, key).Result()
	if err != nil {
		return nil, err
	}
	if len(data) == 0 {
		return nil, errors.New("refresh token not found")
	}

	token := &domain.RefreshToken{
		TokenHash: hash,
	}
	if v, ok := data["id"]; ok {
		token.ID = v
	}
	if v, ok := data["user_id"]; ok {
		token.UserID = v
	}
	if v, ok := data["expires_at"]; ok {
		if ts, err := parseInt64(v); err == nil {
			token.ExpiresAt = time.Unix(ts, 0)
		}
	}
	if v, ok := data["created_at"]; ok {
		if ts, err := parseInt64(v); err == nil {
			token.CreatedAt = time.Unix(ts, 0)
		}
	}
	token.Revoked = data["revoked"] == "1" || data["revoked"] == "true"
	token.Reused = data["reused"] == "1" || data["reused"] == "true"
	return token, nil
}

func (r *RedisRefreshTokenRepository) Revoke(id string) error {
	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		for hash, token := range r.fallback {
			if token.ID == id {
				token.Revoked = true
				r.fallback[hash] = token
				return nil
			}
		}
		return errors.New("refresh token not found")
	}

	// Need to find by ID first (inefficient but Redis doesn't support secondary index easily)
	// In production, maintain a user_id -> token_hashes set
	ctx := context.Background()
	pattern := r.prefix + "*"
	iter := r.client.Scan(ctx, 0, pattern, 100).Iterator()
	for iter.Next(ctx) {
		key := iter.Val()
		data, _ := r.client.HGetAll(ctx, key).Result()
		if data["id"] == id {
			return r.client.HSet(ctx, key, "revoked", "1").Err()
		}
	}
	return errors.New("refresh token not found")
}

func (r *RedisRefreshTokenRepository) MarkReused(id string) error {
	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		for hash, token := range r.fallback {
			if token.ID == id {
				token.Reused = true
				r.fallback[hash] = token
				return nil
			}
		}
		return errors.New("refresh token not found")
	}

	ctx := context.Background()
	pattern := r.prefix + "*"
	iter := r.client.Scan(ctx, 0, pattern, 100).Iterator()
	for iter.Next(ctx) {
		key := iter.Val()
		data, _ := r.client.HGetAll(ctx, key).Result()
		if data["id"] == id {
			return r.client.HSet(ctx, key, "reused", "1").Err()
		}
	}
	return errors.New("refresh token not found")
}

func parseInt64(s string) (int64, error) {
	var n int64
	for _, c := range s {
		if c < '0' || c > '9' {
			return 0, errors.New("not an integer")
		}
		n = n*10 + int64(c-'0')
	}
	return n, nil
}