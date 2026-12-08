package repository

import (
	"errors"
	"log"
	"sort"
	"sync"
	"time"

	"agentra/services/api/internal/domain"
	"github.com/gocql/gocql"
	"github.com/google/uuid"
)

// ScyllaSessionRepository implements domain.SessionRepository using ScyllaDB
type ScyllaSessionRepository struct {
	session    *gocql.Session
	fallback   map[string]map[string]*domain.ChatSessionPayload // userID -> sessionID -> payload
	fallbackMsgs map[string][]domain.ChatMessage // sessionID -> messages
	mu         sync.RWMutex
	isOnline   bool
}

func NewScyllaSessionRepository(hosts []string, keyspace string) *ScyllaSessionRepository {
	r := &ScyllaSessionRepository{
		fallback:     make(map[string]map[string]*domain.ChatSessionPayload),
		fallbackMsgs: make(map[string][]domain.ChatMessage),
		isOnline:     false,
	}

	cluster := gocql.NewCluster(hosts...)
	cluster.Keyspace = keyspace
	cluster.Consistency = gocql.Quorum
	cluster.Timeout = 5 * time.Second
	cluster.ConnectTimeout = 5 * time.Second
	cluster.NumConns = 4
	cluster.RetryPolicy = &gocql.SimpleRetryPolicy{NumRetries: 2}

	session, err := cluster.CreateSession()
	if err != nil {
		log.Printf("⚠️  [ScyllaDB Session] Could not connect: %v. Using in-memory fallback.", err)
		return r
	}

	r.session = session
	r.isOnline = true
	log.Printf("✅ [ScyllaDB Session] Connected to ScyllaDB on %v, keyspace: %s", hosts, keyspace)
	return r
}

func (r *ScyllaSessionRepository) Create(payload *domain.ChatSessionPayload) error {
	if payload.SessionID == "" {
		payload.SessionID = uuid.New().String()
	}
	if payload.LastUpdated.IsZero() {
		payload.LastUpdated = time.Now()
	}

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		if r.fallback[payload.UserID] == nil {
			r.fallback[payload.UserID] = make(map[string]*domain.ChatSessionPayload)
		}
		r.fallback[payload.UserID][payload.SessionID] = payload
		return nil
	}

	query := `INSERT INTO chat_sessions (user_id, updated_at, session_id, title, last_message, is_pinned, category, created_at)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
	return r.session.Query(query,
		payload.UserID, payload.LastUpdated, payload.SessionID,
		payload.Title, payload.LastMessage, payload.IsPinned, payload.Category,
		payload.LastUpdated,
	).Exec()
}

func (r *ScyllaSessionRepository) Get(sessionID string) (*domain.ChatSessionPayload, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		for _, sessions := range r.fallback {
			if p, ok := sessions[sessionID]; ok {
				return p, nil
			}
		}
		return nil, errors.New("session not found")
	}

	var payload domain.ChatSessionPayload
	var lastMessage, category *string
	var isPinned *bool
	query := `SELECT session_id, user_id, title, last_message, is_pinned, category, updated_at, messages
	          FROM chat_sessions WHERE session_id = ? LIMIT 1`
	err := r.session.Query(query, sessionID).Scan(
		&payload.SessionID, &payload.UserID, &payload.Title,
		&lastMessage, &isPinned, &category, &payload.LastUpdated, &payload.Messages,
	)
	if err != nil {
		return nil, err
	}
	if lastMessage != nil {
		payload.LastMessage = *lastMessage
	}
	if isPinned != nil {
		payload.IsPinned = *isPinned
	}
	if category != nil {
		payload.Category = *category
	}
	return &payload, nil
}

func (r *ScyllaSessionRepository) GetByUserID(userID string, limit, offset int) ([]*domain.ChatSessionPayload, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		userSessions := r.fallback[userID]
		var payloads []*domain.ChatSessionPayload
		for _, p := range userSessions {
			payloads = append(payloads, p)
		}
		sort.Slice(payloads, func(i, j int) bool {
			return payloads[i].LastUpdated.After(payloads[j].LastUpdated)
		})
		if offset >= len(payloads) {
			return []*domain.ChatSessionPayload{}, nil
		}
		end := offset + limit
		if end > len(payloads) {
			end = len(payloads)
		}
		return payloads[offset:end], nil
	}

	var payloads []*domain.ChatSessionPayload
	var lastMessage, category *string
	var isPinned *bool

	iter := r.session.Query(
		`SELECT session_id, title, last_message, is_pinned, category, updated_at, messages FROM chat_sessions WHERE user_id = ?`,
		userID,
	).Iter()

	var payload domain.ChatSessionPayload
	payload.UserID = userID
	for iter.Scan(&payload.SessionID, &payload.Title, &lastMessage, &isPinned, &category, &payload.LastUpdated, &payload.Messages) {
		if lastMessage != nil {
			payload.LastMessage = *lastMessage
		}
		if isPinned != nil {
			payload.IsPinned = *isPinned
		}
		if category != nil {
			payload.Category = *category
		}
		payloads = append(payloads, &payload)
		payload = domain.ChatSessionPayload{UserID: userID}
		lastMessage, category, isPinned = nil, nil, nil
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}

	sort.Slice(payloads, func(i, j int) bool {
		return payloads[i].LastUpdated.After(payloads[j].LastUpdated)
	})
	if offset >= len(payloads) {
		return []*domain.ChatSessionPayload{}, nil
	}
	end := offset + limit
	if end > len(payloads) {
		end = len(payloads)
	}
	return payloads[offset:end], nil
}

func (r *ScyllaSessionRepository) Update(payload *domain.ChatSessionPayload) error {
	payload.LastUpdated = time.Now()

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		if r.fallback[payload.UserID] != nil {
			r.fallback[payload.UserID][payload.SessionID] = payload
		}
		return nil
	}

	query := `INSERT INTO chat_sessions (user_id, updated_at, session_id, title, last_message, is_pinned, category, created_at, messages)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
	return r.session.Query(query,
		payload.UserID, payload.LastUpdated, payload.SessionID,
		payload.Title, payload.LastMessage, payload.IsPinned, payload.Category,
		payload.LastUpdated, payload.Messages,
	).Exec()
}

func (r *ScyllaSessionRepository) Delete(sessionID string) error {
	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		for _, sessions := range r.fallback {
			delete(sessions, sessionID)
		}
		delete(r.fallbackMsgs, sessionID)
		return nil
	}

	// First find the user_id and updated_at for this session
	var userID string
	var updatedAt time.Time
	iter := r.session.Query(
		`SELECT user_id, updated_at FROM chat_sessions WHERE session_id = ?`, sessionID,
	).Iter()
	if iter.Scan(&userID, &updatedAt) {
		// Delete by composite key
		r.session.Query(
			`DELETE FROM chat_sessions WHERE user_id = ? AND updated_at = ? AND session_id = ?`,
			userID, updatedAt, sessionID,
		).Exec()
	}
	iter.Close()

	// Also delete messages
	r.session.Query(`DELETE FROM chat_messages WHERE session_id = ?`, sessionID).Exec()

	return nil
}

// --- Message methods ---

func (r *ScyllaSessionRepository) AddMessage(sessionID string, msg *domain.ChatMessage) error {
	if msg.ID == "" {
		msg.ID = uuid.New().String()
	}
	if msg.Timestamp.IsZero() {
		msg.Timestamp = time.Now()
	}
	msg.SessionID = sessionID

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallbackMsgs[sessionID] = append(r.fallbackMsgs[sessionID], *msg)
		return nil
	}

	query := `INSERT INTO chat_messages (session_id, timestamp, message_id, role, content)
	          VALUES (?, ?, ?, ?, ?)`
	return r.session.Query(query,
		msg.SessionID, msg.Timestamp, msg.ID, msg.Role, msg.Content,
	).Exec()
}

func (r *ScyllaSessionRepository) GetMessages(sessionID string, limit, offset int) ([]*domain.ChatMessage, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		msgs := r.fallbackMsgs[sessionID]
		result := make([]*domain.ChatMessage, len(msgs))
		for i := range msgs {
			result[i] = &msgs[i]
		}
		return result, nil
	}

	var messages []*domain.ChatMessage
	iter := r.session.Query(
		`SELECT session_id, timestamp, message_id, role, content FROM chat_messages WHERE session_id = ?`,
		sessionID,
	).Iter()

	var msg domain.ChatMessage
	for iter.Scan(&msg.SessionID, &msg.Timestamp, &msg.ID, &msg.Role, &msg.Content) {
		messages = append(messages, &msg)
		msg = domain.ChatMessage{}
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}
	return messages, nil
}