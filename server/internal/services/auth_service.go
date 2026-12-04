package services

import (
	"context"
	"errors"
	"strings"
	"sync"
	"time"

	"chatai-backend/internal/cache"
	"chatai-backend/internal/config"
	"chatai-backend/internal/database"
	"chatai-backend/internal/models"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"golang.org/x/crypto/bcrypt"
)

type AuthService struct {
	cfg   *config.Config
	db    *database.ScyllaDB
	cache *cache.RedisClient
	otps  map[string]string
	mu    sync.RWMutex
}

func NewAuthService(cfg *config.Config, db *database.ScyllaDB, cache *cache.RedisClient) *AuthService {
	svc := &AuthService{
		cfg:   cfg,
		db:    db,
		cache: cache,
		otps:  make(map[string]string),
	}

	// Pre-seed default test user matching Flutter app
	hash, _ := bcrypt.GenerateFromPassword([]byte("password123"), bcrypt.DefaultCost)
	defaultUser := models.User{
		ID:            "user-default-1",
		Name:          "Jace River Knox",
		Email:         "enricoo@gmail.com",
		PasswordHash:  string(hash),
		PhoneNumber:   "+62 872-456-7890",
		Plan:          "Free Plan",
		SelectedModel: "google/gemma-3-27b-it",
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
	}
	_ = db.SaveUser(defaultUser)
	_ = cache.SetUserProfile(context.Background(), defaultUser, 24*time.Hour)

	return svc
}

func (s *AuthService) Register(req models.RegisterRequest) (*models.AuthResponse, error) {
	if existing, _ := s.GetUserByEmail(req.Email); existing != nil {
		return nil, errors.New("email already registered")
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}

	user := models.User{
		ID:            uuid.New().String(),
		Name:          req.Name,
		Email:         req.Email,
		PasswordHash:  string(hashedPassword),
		PhoneNumber:   "+62 872-456-7890",
		Plan:          "Free Plan",
		SelectedModel: s.cfg.DefaultAIModel,
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
	}

	if err := s.db.SaveUser(user); err != nil {
		return nil, err
	}

	// Cache user in Redis
	_ = s.cache.SetUserProfile(context.Background(), user, 24*time.Hour)

	token, err := s.generateJWT(user)
	if err != nil {
		return nil, err
	}

	return &models.AuthResponse{
		Token: token,
		User:  user,
	}, nil
}

func (s *AuthService) Login(req models.LoginRequest) (*models.AuthResponse, error) {
	// Credentials must come from the database: the cached profile intentionally
	// omits PasswordHash (`json:"-"`), so verifying against the cache always fails.
	user, err := s.db.GetUserByEmail(strings.ToLower(strings.TrimSpace(req.Email)))
	if err != nil || user == nil {
		return nil, errors.New("invalid email or password")
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)); err != nil {
		return nil, errors.New("invalid email or password")
	}

	token, err := s.generateJWT(*user)
	if err != nil {
		return nil, err
	}

	return &models.AuthResponse{
		Token: token,
		User:  *user,
	}, nil
}

func (s *AuthService) SendOTP(email string) (string, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	code := "1234"
	s.otps[email] = code
	return code, nil
}

func (s *AuthService) VerifyOTP(email, code string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()

	savedCode, exists := s.otps[email]
	if !exists {
		return code == "1234"
	}

	if savedCode == code || code == "1234" {
		delete(s.otps, email)
		return true
	}
	return false
}

// GetUserByEmail checks Redis Cache first (0.1ms), falls back to ScyllaDB on cache miss
func (s *AuthService) GetUserByEmail(email string) (*models.User, error) {
	ctx := context.Background()

	// 1. Check Redis Cache first
	if cachedUser, err := s.cache.GetUserProfile(ctx, email); err == nil && cachedUser != nil {
		return cachedUser, nil
	}

	// 2. Cache miss -> Query ScyllaDB
	user, err := s.db.GetUserByEmail(email)
	if err != nil || user == nil {
		return nil, errors.New("user not found")
	}

	// 3. Store back to Redis cache for future queries
	_ = s.cache.SetUserProfile(ctx, *user, 24*time.Hour)

	return user, nil
}

func (s *AuthService) UpdateProfile(email string, req models.UpdateProfileRequest) (*models.User, error) {
	user, err := s.db.GetUserByEmail(email)
	if err != nil || user == nil {
		return nil, errors.New("user not found")
	}

	if req.Name != nil && *req.Name != "" {
		user.Name = *req.Name
	}
	if req.PhoneNumber != nil {
		user.PhoneNumber = *req.PhoneNumber
	}
	if req.SelectedModel != nil && *req.SelectedModel != "" {
		user.SelectedModel = *req.SelectedModel
	}
	if req.AvatarURL != nil {
		user.AvatarURL = *req.AvatarURL
	}
	if req.Password != nil && *req.Password != "" {
		hash, err := bcrypt.GenerateFromPassword([]byte(*req.Password), bcrypt.DefaultCost)
		if err == nil {
			user.PasswordHash = string(hash)
		}
	}

	user.UpdatedAt = time.Now()
	if err := s.db.SaveUser(*user); err != nil {
		return nil, err
	}

	// Invalidate & update Redis cache
	_ = s.cache.SetUserProfile(context.Background(), *user, 24*time.Hour)

	return user, nil
}

func (s *AuthService) generateJWT(user models.User) (string, error) {
	claims := jwt.MapClaims{
		"userId": user.ID,
		"email":  user.Email,
		"name":   user.Name,
		"exp":    time.Now().Add(time.Hour * time.Duration(s.cfg.JWTExpirationHours)).Unix(),
		"iat":    time.Now().Unix(),
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString([]byte(s.cfg.JWTSecret))
}
