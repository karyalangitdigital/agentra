package domain

// Request/Response DTOs for HTTP transport layer

// RegisterRequest for user registration
type RegisterRequest struct {
	Name     string `json:"name" binding:"required"`
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required,min=6"`
}

// LoginRequest for user login
type LoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required"`
}

// UpdateProfileRequest for updating user profile
type UpdateProfileRequest struct {
	Name          *string `json:"name,omitempty"`
	PhoneNumber   *string `json:"phoneNumber,omitempty"`
	SelectedModel *string `json:"selectedModel,omitempty"`
	AvatarURL     *string `json:"avatarUrl,omitempty"`
	Password      *string `json:"password,omitempty"`
}

// AuthResponse contains tokens and user info
type AuthResponse struct {
	AccessToken  string `json:"accessToken"`
	RefreshToken string `json:"refreshToken"`
	User         *User  `json:"user"`
}

// RefreshRequest for token refresh
type RefreshRequest struct {
	RefreshToken string `json:"refreshToken" binding:"required"`
}

// RefreshResponse for token refresh
type RefreshResponse struct {
	AccessToken string `json:"accessToken"`
}

// SendOTPRequest payload
type SendOTPRequest struct {
	Email string `json:"email" binding:"required,email"`
}

// VerifyOTPRequest payload
type VerifyOTPRequest struct {
	Email string `json:"email" binding:"required,email"`
	Code  string `json:"code" binding:"required"`
}

// ErrorResponse standard error response
type ErrorResponse struct {
	Code       string `json:"code"`
	Message    string `json:"message"`
	RequestID  string `json:"requestId,omitempty"`
}

// HealthResponse for health check endpoint
type HealthResponse struct {
	Status    string            `json:"status"`
	Version   string            `json:"version"`
	Timestamp string            `json:"timestamp"`
	Services  map[string]string `json:"services"`
}

// ReadinessResponse for readiness check endpoint
type ReadinessResponse struct {
	Ready    bool              `json:"ready"`
	Checks   map[string]string `json:"checks"`
}