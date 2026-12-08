package cache

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log"
	"strings"
	"sync"
	"time"
	"unicode"

	"agentra/services/api/internal/domain"

	"github.com/redis/go-redis/v9"
)

type RedisClient struct {
	client   *redis.Client
	isOnline bool
	// In-memory fallback
	fallbackStore map[string]string
	mu            sync.RWMutex
}

func NewRedisClient(addr string, password string, dbIndex int) *RedisClient {
	rc := &RedisClient{
		fallbackStore: make(map[string]string),
	}

	rdb := redis.NewClient(&redis.Options{
		Addr:         addr,
		Password:     password,
		DB:           dbIndex,
		DialTimeout:  3 * time.Second,
		ReadTimeout:  3 * time.Second,
		WriteTimeout: 3 * time.Second,
		PoolSize:     20,
	})

	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()

	if err := rdb.Ping(ctx).Err(); err != nil {
		log.Printf("⚠️  [Redis] Could not connect to Redis at '%s'. Using in-memory cache fallback: %v", addr, err)
		rc.isOnline = false
		return rc
	}

	rc.client = rdb
	rc.isOnline = true
	log.Printf("✅ [Redis] Connected successfully to Redis Cache on %s", addr)
	return rc
}

func (r *RedisClient) Close() {
	if r.client != nil {
		_ = r.client.Close()
	}
}

// IsOnline reports whether the process is talking to a real Redis server.
func (r *RedisClient) IsOnline() bool { return r.isOnline }

// ========================================================
// 1. User Profile & Session Caching
// ========================================================

func (r *RedisClient) SetUserProfile(ctx context.Context, user domain.User, ttl time.Duration) error {
	data, err := json.Marshal(user)
	if err != nil {
		return err
	}

	key := fmt.Sprintf("user:profile:%s", user.Email)
	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallbackStore[key] = string(data)
		return nil
	}

	return r.client.Set(ctx, key, data, ttl).Err()
}

func (r *RedisClient) GetUserProfile(ctx context.Context, email string) (*domain.User, error) {
	key := fmt.Sprintf("user:profile:%s", email)

	if !r.isOnline || r.client == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		if val, exists := r.fallbackStore[key]; exists {
			var u domain.User
			if err := json.Unmarshal([]byte(val), &u); err == nil {
				return &u, nil
			}
		}
		return nil, redis.Nil
	}

	val, err := r.client.Get(ctx, key).Result()
	if err != nil {
		return nil, err
	}

	var user domain.User
	if err := json.Unmarshal([]byte(val), &user); err != nil {
		return nil, err
	}
	return &user, nil
}

func (r *RedisClient) InvalidateUserProfile(ctx context.Context, email string) {
	key := fmt.Sprintf("user:profile:%s", email)
	if r.isOnline && r.client != nil {
		_ = r.client.Del(ctx, key).Err()
	} else {
		r.mu.Lock()
		delete(r.fallbackStore, key)
		r.mu.Unlock()
	}
}

// ========================================================
// 2. AI Semantic Prompt Caching (Cost Saver - 24 Hour TTL)
// ========================================================

func (r *RedisClient) GetCachedAIResponse(ctx context.Context, prompt string, model string) (string, bool) {
	clean := normalizeSemanticPrompt(prompt)
	if len(clean) < 3 {
		return "", false
	}

	hash := hashPrompt(clean, model)
	key := fmt.Sprintf("ai:cache:%s", hash)

	if !r.isOnline || r.client == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		if val, exists := r.fallbackStore[key]; exists && val != "" {
			return val, true
		}
		return "", false
	}

	val, err := r.client.Get(ctx, key).Result()
	if err != nil || val == "" {
		return "", false
	}
	return val, true
}

func (r *RedisClient) SetCachedAIResponse(ctx context.Context, prompt string, model string, response string, ttl time.Duration) {
	if response == "" {
		return
	}
	clean := normalizeSemanticPrompt(prompt)
	if len(clean) < 3 {
		return
	}

	hash := hashPrompt(clean, model)
	key := fmt.Sprintf("ai:cache:%s", hash)

	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		r.fallbackStore[key] = response
		r.mu.Unlock()
		return
	}

	_ = r.client.Set(ctx, key, response, ttl).Err()
}

// ========================================================
// 3. Distributed Rate Limiter with TTL
// ========================================================

func (r *RedisClient) AllowRateLimit(ctx context.Context, clientIP string, limit int64, window time.Duration) (bool, int64) {
	key := fmt.Sprintf("ratelimit:%s:%d", clientIP, time.Now().Unix()/int64(window.Seconds()))

	if !r.isOnline || r.client == nil {
		// In fallback mode, allow request
		return true, 1
	}

	pipe := r.client.Pipeline()
	incr := pipe.Incr(ctx, key)
	pipe.Expire(ctx, key, window*2)
	_, err := pipe.Exec(ctx)
	if err != nil {
		return true, 1
	}

	count := incr.Val()
	return count <= limit, count
}

func normalizeSemanticPrompt(prompt string) string {
	clean := strings.ToLower(prompt)
	clean = strings.Map(func(r rune) rune {
		if unicode.IsPunct(r) || unicode.IsSymbol(r) {
			return ' '
		}
		return r
	}, clean)
	words := strings.Fields(clean)
	return strings.Join(words, " ")
}

func hashPrompt(normalizedPrompt, model string) string {
	hasher := sha256.New()
	hasher.Write([]byte(fmt.Sprintf("%s:%s", model, normalizedPrompt)))
	return hex.EncodeToString(hasher.Sum(nil))[:32]
}

// --- Refresh Token Repository Methods ---

func (r *RedisClient) Create(token *domain.RefreshToken) error {
	data, err := json.Marshal(token)
	if err != nil {
		return err
	}

	key := fmt.Sprintf("refresh_token:%s", token.ID)
	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallbackStore[key] = string(data)
		return nil
	}

	return r.client.Set(context.Background(), key, data, 0).Err()
}

func (r *RedisClient) GetByTokenHash(hash string) (*domain.RefreshToken, error) {
	// Need to scan all tokens to find by hash - using a secondary index
	key := fmt.Sprintf("refresh_token_hash:%s", hash)

	if !r.isOnline || r.client == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		if val, exists := r.fallbackStore[key]; exists {
			var t domain.RefreshToken
			if err := json.Unmarshal([]byte(val), &t); err == nil {
				return &t, nil
			}
		}
		return nil, redis.Nil
	}

	val, err := r.client.Get(context.Background(), key).Result()
	if err != nil {
		return nil, err
	}

	var token domain.RefreshToken
	if err := json.Unmarshal([]byte(val), &token); err != nil {
		return nil, err
	}
	return &token, nil
}

func (r *RedisClient) Revoke(id string) error {
	key := fmt.Sprintf("refresh_token:%s", id)

	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		delete(r.fallbackStore, key)
		return nil
	}

	return r.client.Del(context.Background(), key).Err()
}

func (r *RedisClient) MarkReused(id string) error {
	key := fmt.Sprintf("refresh_token:%s", id)

	if !r.isOnline || r.client == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		if val, exists := r.fallbackStore[key]; exists {
			var t domain.RefreshToken
			if err := json.Unmarshal([]byte(val), &t); err == nil {
				t.Reused = true
				data, _ := json.Marshal(t)
				r.fallbackStore[key] = string(data)
			}
		}
		return nil
	}

	// For Redis, get, modify, set
	val, err := r.client.Get(context.Background(), key).Result()
	if err != nil {
		return err
	}
	var t domain.RefreshToken
	if err := json.Unmarshal([]byte(val), &t); err != nil {
		return err
	}
	t.Reused = true
	data, _ := json.Marshal(t)
	return r.client.Set(context.Background(), key, data, 0).Err()
}

