package database

import (
	"errors"
	"log"
	"sort"
	"strings"
	"sync"
	"time"

	"chatai-backend/internal/models"

	"github.com/gocql/gocql"
)

type ScyllaDB struct {
	Session *gocql.Session
	// In-memory fallback if ScyllaDB server is offline during development
	fallbackUsers    map[string]models.User
	fallbackMessages map[string][]models.ChatMessage
	fallbackSessions map[string]map[string]models.ChatSession
	mu               sync.RWMutex
	isOnline         bool
}

// NewScyllaDB creates and connects to ScyllaDB cluster
func NewScyllaDB(hosts []string, keyspace string) *ScyllaDB {
	db := &ScyllaDB{
		fallbackUsers:    make(map[string]models.User),
		fallbackMessages: make(map[string][]models.ChatMessage),
		fallbackSessions: make(map[string]map[string]models.ChatSession),
		isOnline:         false,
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
		log.Printf("⚠️  [ScyllaDB] Could not connect to cluster (%s). Operating in-memory fallback mode: %v", strings.Join(hosts, ", "), err)
		return db
	}

	db.Session = session
	db.isOnline = true
	log.Printf("✅ [ScyllaDB] Successfully connected to ScyllaDB cluster on hosts: %v, Keyspace: %s", hosts, keyspace)
	return db
}

func (db *ScyllaDB) Close() {
	if db.Session != nil {
		db.Session.Close()
	}
}

// --- USER REPOSITORY METHODS ---

func (db *ScyllaDB) SaveUser(user models.User) error {
	if !db.isOnline || db.Session == nil {
		db.mu.Lock()
		defer db.mu.Unlock()
		db.fallbackUsers[user.Email] = user
		return nil
	}

	query := `INSERT INTO users (email, id, name, password_hash, phone_number, avatar_url, plan, selected_model, created_at, updated_at) 
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`

	return db.Session.Query(query,
		user.Email,
		user.ID,
		user.Name,
		user.PasswordHash,
		user.PhoneNumber,
		user.AvatarURL,
		user.Plan,
		user.SelectedModel,
		user.CreatedAt,
		user.UpdatedAt,
	).Exec()
}

func (db *ScyllaDB) GetUserByEmail(email string) (*models.User, error) {
	if !db.isOnline || db.Session == nil {
		db.mu.RLock()
		defer db.mu.RUnlock()
		user, exists := db.fallbackUsers[email]
		if !exists {
			return nil, errors.New("user not found")
		}
		return &user, nil
	}

	var user models.User
	query := `SELECT email, id, name, password_hash, phone_number, avatar_url, plan, selected_model, created_at, updated_at 
	          FROM users WHERE email = ? LIMIT 1`

	err := db.Session.Query(query, email).Scan(
		&user.Email,
		&user.ID,
		&user.Name,
		&user.PasswordHash,
		&user.PhoneNumber,
		&user.AvatarURL,
		&user.Plan,
		&user.SelectedModel,
		&user.CreatedAt,
		&user.UpdatedAt,
	)
	if err != nil {
		return nil, err
	}
	return &user, nil
}

// --- CHAT MESSAGES REPOSITORY METHODS ---

func (db *ScyllaDB) SaveChatMessage(msg models.ChatMessage) error {
	if !db.isOnline || db.Session == nil {
		db.mu.Lock()
		defer db.mu.Unlock()
		db.fallbackMessages[msg.SessionID] = append(db.fallbackMessages[msg.SessionID], msg)
		return nil
	}

	query := `INSERT INTO chat_messages (session_id, timestamp, message_id, role, content) 
	          VALUES (?, ?, ?, ?, ?)`

	return db.Session.Query(query,
		msg.SessionID,
		msg.Timestamp,
		msg.ID,
		msg.Role,
		msg.Content,
	).Exec()
}

func (db *ScyllaDB) GetSessionMessages(sessionID string) ([]models.ChatMessage, error) {
	if !db.isOnline || db.Session == nil {
		db.mu.RLock()
		defer db.mu.RUnlock()
		return db.fallbackMessages[sessionID], nil
	}

	var messages []models.ChatMessage
	query := `SELECT session_id, timestamp, message_id, role, content 
	          FROM chat_messages WHERE session_id = ? ORDER BY timestamp ASC`

	iter := db.Session.Query(query, sessionID).Iter()
	var msg models.ChatMessage
	for iter.Scan(&msg.SessionID, &msg.Timestamp, &msg.ID, &msg.Role, &msg.Content) {
		messages = append(messages, msg)
	}

	if err := iter.Close(); err != nil {
		return nil, err
	}
	return messages, nil
}

// --- CHAT SESSIONS REPOSITORY METHODS ---

// SaveChatSession saves or updates a session for a user
func (db *ScyllaDB) SaveChatSession(session models.ChatSession) error {
	db.mu.Lock()
	defer db.mu.Unlock()

	if db.fallbackSessions[session.UserID] == nil {
		db.fallbackSessions[session.UserID] = make(map[string]models.ChatSession)
	}
	db.fallbackSessions[session.UserID][session.ID] = session

	if !db.isOnline || db.Session == nil {
		return nil
	}

	query := `INSERT INTO chat_sessions (user_id, updated_at, session_id, title, created_at)
	          VALUES (?, ?, ?, ?, ?)`
	return db.Session.Query(query,
		session.UserID,
		session.LastUpdated,
		session.ID,
		session.Title,
		session.LastUpdated,
	).Exec()
}

// GetUserChatSessions returns all chat sessions for a user
func (db *ScyllaDB) GetUserChatSessions(userID string) ([]models.ChatSession, error) {
	db.mu.RLock()
	defer db.mu.RUnlock()

	userSessionsMap := db.fallbackSessions[userID]
	var sessions []models.ChatSession
	for _, s := range userSessionsMap {
		sessions = append(sessions, s)
	}

	sort.Slice(sessions, func(i, j int) bool {
		return sessions[i].LastUpdated.After(sessions[j].LastUpdated)
	})

	return sessions, nil
}

// DeleteChatSession deletes a chat session
func (db *ScyllaDB) DeleteChatSession(userID, sessionID string) error {
	db.mu.Lock()
	defer db.mu.Unlock()

	if userSessionsMap := db.fallbackSessions[userID]; userSessionsMap != nil {
		delete(userSessionsMap, sessionID)
	}

	return nil
}
