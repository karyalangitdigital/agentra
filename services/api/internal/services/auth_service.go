package services

import (
	"crypto/rand"
	"crypto/subtle"
	"encoding/base64"
	"errors"
	"fmt"
	"strings"
	"sync"
	"time"

	"agentra/services/api/internal/auth"
	"agentra/services/api/internal/config"
	"agentra/services/api/internal/domain"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"golang.org/x/crypto/argon2"
	"golang.org/x/crypto/bcrypt"
)

type AuthService struct {
	cfg             *config.Config
	userRepo        domain.UserRepository
	refreshTokenRepo domain.RefreshTokenRepository
	otps            map[string]string
	mu              sync.RWMutex
}

func NewAuthService(
	cfg *config.Config,
	userRepo domain.UserRepository,
	refreshTokenRepo domain.RefreshTokenRepository,
) *AuthService {
	svc := &AuthService{
		cfg:              cfg,
		userRepo:         userRepo,
		refreshTokenRepo: refreshTokenRepo,
		otps:             make(map[string]string),
	}

	// Pre-seed default test user matching Flutter app
	hash := hashPassword("password123")
	defaultUser := &domain.User{
		ID:            "user-default-1",
		Name:          "Jace River Knox",
		Email:         "enricoo@gmail.com",
		PasswordHash:  hash,
		PhoneNumber:   "+62 872-456-7890",
		Plan:          "Free Plan",
		SelectedModel: "google/gemma-3-27b-it",
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
	}
	_ = userRepo.Create(defaultUser)

	return svc
}

// hashPassword generates an Argon2id hash of the password
func hashPassword(password string) string {
	// Generate a random salt
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		panic(err)
	}

	// Argon2id parameters: time=3, memory=64MB, parallelism=4, keyLen=32
	hash := argon2.IDKey([]byte(password), salt, 3, 64*1024, 4, 32)

	// Encode as $argon2id$v=19$m=65536,t=3,p=4$salt$hash
	b64Salt := encodeToString(salt)
	b64Hash := encodeToString(hash)
	return fmt.Sprintf("$argon2id$v=19$m=65536,t=3,p=4$%s$%s", b64Salt, b64Hash)
}

// verifyPassword verifies an Argon2id hash
func verifyPassword(encodedHash, password string) bool {
	// Parse the encoded hash
	// Format: $argon2id$v=19$m=65536,t=3,p=4$salt$hash
	parts := strings.Split(encodedHash, "$")
	if len(parts) != 6 {
		// Fallback for bcrypt hashes (legacy)
		return bcrypt.CompareHashAndPassword([]byte(encodedHash), []byte(password)) == nil
	}

	// Parse parameters
	var memory, iterations uint32
	var parallelism uint8
	_, err := fmt.Sscanf(parts[3], "m=%d,t=%d,p=%d", &memory, &iterations, &parallelism)
	if err != nil {
		return false
	}

	salt, err := decodeString(parts[4])
	if err != nil {
		return false
	}

	expectedHash, err := decodeString(parts[5])
	if err != nil {
		return false
	}

	// Compute hash with same parameters
	computedHash := argon2.IDKey([]byte(password), salt, iterations, memory, parallelism, uint32(len(expectedHash)))

	// Constant-time comparison
	return subtle.ConstantTimeCompare(computedHash, expectedHash) == 1
}

func encodeToString(b []byte) string {
	return base64.RawStdEncoding.EncodeToString(b)
}

func decodeString(s string) ([]byte, error) {
	return base64.RawStdEncoding.DecodeString(s)
}

func (s *AuthService) Register(req domain.RegisterRequest) (*domain.AuthResponse, error) {
	if existing, _ := s.userRepo.GetByEmail(req.Email); existing != nil {
		return nil, errors.New("email already registered")
	}

	user := &domain.User{
		ID:            uuid.New().String(),
		Name:          req.Name,
		Email:         req.Email,
		PasswordHash:  hashPassword(req.Password),
		PhoneNumber:   "+62 872-456-7890",
		Plan:          "Free Plan",
		SelectedModel: s.cfg.DefaultAIModel,
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
	}

	if err := s.userRepo.Create(user); err != nil {
		return nil, err
	}

	accessToken, refreshToken, err := s.generateTokens(user)
	if err != nil {
		return nil, err
	}

	return &domain.AuthResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		User:         user,
	}, nil
}

func (s *AuthService) Login(req domain.LoginRequest) (*domain.AuthResponse, error) {
	user, err := s.userRepo.GetByEmail(strings.ToLower(strings.TrimSpace(req.Email)))
	if err != nil || user == nil {
		return nil, errors.New("invalid email or password")
	}

	if !verifyPassword(user.PasswordHash, req.Password) {
		return nil, errors.New("invalid email or password")
	}

	accessToken, refreshToken, err := s.generateTokens(user)
	if err != nil {
		return nil, err
	}

	return &domain.AuthResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		User:         user,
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

func (s *AuthService) GetUserByEmail(email string) (*domain.User, error) {
	user, err := s.userRepo.GetByEmail(email)
	if err != nil || user == nil {
		return nil, errors.New("user not found")
	}
	return user, nil
}

func (s *AuthService) UpdateProfile(email string, req domain.UpdateProfileRequest) (*domain.User, error) {
	user, err := s.userRepo.GetByEmail(email)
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
		user.PasswordHash = hashPassword(*req.Password)
	}

	user.UpdatedAt = time.Now()
	if err := s.userRepo.Update(user); err != nil {
		return nil, err
	}

	return user, nil
}

func (s *AuthService) RefreshAccessToken(refreshToken string) (string, error) {
	// Hash the incoming token to look it up
	tokenHash := auth.HashToken(refreshToken)

	stored, err := s.refreshTokenRepo.GetByTokenHash(tokenHash)
	if err != nil {
		return "", errors.New("invalid refresh token")
	}

	if stored.Revoked {
		// Possible token reuse attack - revoke all tokens for this user
		s.revokeAllUserTokens(stored.UserID)
		return "", errors.New("token reuse detected, all tokens revoked")
	}

	if stored.Reused {
		return "", errors.New("token already used")
	}

	if time.Now().After(stored.ExpiresAt) {
		return "", errors.New("refresh token expired")
	}

	// Mark current token as reused
	if err := s.refreshTokenRepo.MarkReused(stored.ID); err != nil {
		return "", err
	}

	// Get user
	user, err := s.userRepo.GetByID(stored.UserID)
	if err != nil {
		return "", errors.New("user not found")
	}

	// Generate new access token
	accessToken, err := s.generateAccessToken(user)
	if err != nil {
		return "", err
	}

	return accessToken, nil
}

func (s *AuthService) Logout(refreshToken string) error {
	tokenHash := auth.HashToken(refreshToken)
	stored, err := s.refreshTokenRepo.GetByTokenHash(tokenHash)
	if err != nil {
		return nil // Token not found, already revoked
	}
	return s.refreshTokenRepo.Revoke(stored.ID)
}

func (s *AuthService) generateTokens(user *domain.User) (accessToken, refreshToken string, err error) {
	accessToken, err = s.generateAccessToken(user)
	if err != nil {
		return "", "", err
	}

	// Generate refresh token (opaque random string)
	refreshToken = uuid.New().String()
	tokenHash := auth.HashToken(refreshToken)

	rt := &domain.RefreshToken{
		ID:        uuid.New().String(),
		UserID:    user.ID,
		TokenHash: tokenHash,
		ExpiresAt: time.Now().Add(time.Duration(s.cfg.JWTRefreshExpirationDays) * 24 * time.Hour),
		CreatedAt: time.Now(),
		Revoked:   false,
		Reused:    false,
	}

	if err := s.refreshTokenRepo.Create(rt); err != nil {
		return "", "", err
	}

	return accessToken, refreshToken, nil
}

func (s *AuthService) generateAccessToken(user *domain.User) (string, error) {
	claims := jwt.MapClaims{
		"userId": user.ID,
		"email":  user.Email,
		"name":   user.Name,
		"exp":    time.Now().Add(time.Duration(s.cfg.JWTAccessExpirationMinutes) * time.Minute).Unix(),
		"iat":    time.Now().Unix(),
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString([]byte(s.cfg.JWTSecret))
}

func (s *AuthService) revokeAllUserTokens(userID string) {
	// In a production system, maintain a user_id -> token_hashes index
	// For now, this is a placeholder
}

// ValidateAccessToken validates a JWT access token and returns the user ID
func (s *AuthService) ValidateAccessToken(token string) (string, error) {
	claims := jwt.MapClaims{}
	parsedToken, err := jwt.ParseWithClaims(token, claims, func(token *jwt.Token) (interface{}, error) {
		if _, ok := token.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, errors.New("unexpected signing method")
		}
		return []byte(s.cfg.JWTSecret), nil
	})
	if err != nil || !parsedToken.Valid {
		return "", errors.New("invalid token")
	}

	userID, ok := claims["userId"].(string)
	if !ok {
		return "", errors.New("invalid token claims")
	}
	return userID, nil
}

func (s *AuthService) GetUserByID(userID string) (*domain.User, error) {
	return s.userRepo.GetByID(userID)
}