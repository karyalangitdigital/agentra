package services

import (
	"context"
	"errors"
	"time"

	"agentra/services/api/internal/config"
	"agentra/services/api/internal/domain"

	"github.com/google/uuid"
)

type ChatService struct {
	cfg         *config.Config
	sessionRepo domain.SessionRepository
	authService *AuthService
	aiService   *AIService
}

func NewChatService(
	cfg *config.Config,
	sessionRepo domain.SessionRepository,
	authService *AuthService,
) *ChatService {
	return &ChatService{
		cfg:         cfg,
		sessionRepo: sessionRepo,
		authService: authService,
		aiService:   NewAIService(cfg),
	}
}

func (s *ChatService) StreamChat(ctx context.Context, req domain.ChatRequest, userID string, chunkChan chan<- string, errChan chan<- error) {
	defer close(chunkChan)
	defer close(errChan)

	// If sessionID is provided, load existing session; else create new
	sessionID := req.SessionID
	var session *domain.ChatSessionPayload

	if sessionID != "" {
		var err error
		session, err = s.sessionRepo.Get(sessionID)
		if err != nil {
			errChan <- errors.New("session not found")
			return
		}
		// Verify ownership
		if session.UserID != userID {
			errChan <- errors.New("unauthorized: session belongs to another user")
			return
		}
	} else {
		// Create new session
		sessionID = uuid.New().String()
		session = &domain.ChatSessionPayload{
			SessionID:   sessionID,
			UserID:      userID,
			Title:       "New Chat",
			LastMessage: "",
			LastUpdated: time.Now(),
			IsPinned:    false,
			Category:    "general",
		}
	}

	// Stream from AI (AI service expects domain.ChatRequest)
	s.aiService.StreamChat(ctx, req, "", chunkChan, errChan)
}

func (s *ChatService) ListSessions(userID string, limit, offset int) ([]*domain.ChatSessionPayload, error) {
	return s.sessionRepo.GetByUserID(userID, limit, offset)
}

func (s *ChatService) GetSession(userID, sessionID string) (*domain.ChatSessionPayload, error) {
	session, err := s.sessionRepo.Get(sessionID)
	if err != nil {
		return nil, err
	}
	if session.UserID != userID {
		return nil, errors.New("unauthorized: session belongs to another user")
	}

	// Load messages separately if needed
	messages, err := s.sessionRepo.GetMessages(sessionID, 50, 0)
	if err == nil && len(messages) > 0 {
		// Could attach messages to session if needed
		_ = messages
	}

	return session, nil
}

func (s *ChatService) DeleteSession(userID, sessionID string) error {
	session, err := s.sessionRepo.Get(sessionID)
	if err != nil {
		return err
	}
	if session.UserID != userID {
		return errors.New("unauthorized: session belongs to another user")
	}
	return s.sessionRepo.Delete(sessionID)
}

func (s *ChatService) AddMessage(userID, sessionID string, msg *domain.ChatMessage) error {
	session, err := s.sessionRepo.Get(sessionID)
	if err != nil {
		return err
	}
	if session.UserID != userID {
		return errors.New("unauthorized: session belongs to another user")
	}

	msg.SessionID = sessionID
	if msg.ID == "" {
		msg.ID = uuid.New().String()
	}
	if msg.Timestamp.IsZero() {
		msg.Timestamp = time.Now()
	}

	return s.sessionRepo.AddMessage(sessionID, msg)
}