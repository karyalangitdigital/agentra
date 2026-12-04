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
	"github.com/google/uuid"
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

// IsOnline reports whether the process is talking to a real ScyllaDB cluster
// instead of the in-memory fallback.
func (db *ScyllaDB) IsOnline() bool { return db.isOnline && db.Session != nil }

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
	if msg.ID == "" {
		msg.ID = uuid.New().String()
	}
	if msg.Timestamp.IsZero() {
		msg.Timestamp = time.Now()
	}

	if !db.isOnline || db.Session == nil {
		db.mu.Lock()
		defer db.mu.Unlock()
		db.fallbackMessages[msg.SessionID] = append(db.fallbackMessages[msg.SessionID], msg)
		return nil
	}

	return db.insertChatMessage(msg)
}

// insertChatMessage writes a message row; callers must hold db.mu when the
// in-memory fallback needs to stay consistent.
func (db *ScyllaDB) insertChatMessage(msg models.ChatMessage) error {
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

	return db.getSessionMessagesFromScylla(sessionID)
}

// --- CHAT SESSIONS REPOSITORY METHODS ---

// SaveChatSession upserts a session. updated_at is a clustering key, so after the
// write any row of this session still carrying an older timestamp is removed.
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

	query := `INSERT INTO chat_sessions (user_id, updated_at, session_id, title, last_message, is_pinned, category, created_at)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
	if err := db.Session.Query(query,
		session.UserID,
		session.LastUpdated,
		session.ID,
		session.Title,
		session.LastMessage,
		session.IsPinned,
		session.Category,
		session.LastUpdated,
	).Exec(); err != nil {
		return err
	}

	// Delete rows this session left behind under a previous updated_at value.
	iter := db.Session.Query(
		`SELECT session_id, updated_at FROM chat_sessions WHERE user_id = ?`, session.UserID,
	).Iter()

	var existingID string
	var existingUpdated time.Time
	var stale []time.Time
	for iter.Scan(&existingID, &existingUpdated) {
		if existingID == session.ID && !existingUpdated.Equal(session.LastUpdated) {
			stale = append(stale, existingUpdated)
		}
	}
	if err := iter.Close(); err != nil {
		return err
	}
	for _, updated := range stale {
		if err := db.Session.Query(
			`DELETE FROM chat_sessions WHERE user_id = ? AND updated_at = ? AND session_id = ?`,
			session.UserID, updated, session.ID,
		).Exec(); err != nil {
			return err
		}
	}

	for _, msg := range session.Messages {
		if msg.SessionID == "" {
			msg.SessionID = session.ID
		}
		if msg.Timestamp.IsZero() {
			msg.Timestamp = session.LastUpdated
		}
		if err := db.insertChatMessage(msg); err != nil {
			return err
		}
	}
	return nil
}

// GetUserChatSessions returns all chat sessions for a user
func (db *ScyllaDB) GetUserChatSessions(userID string) ([]models.ChatSession, error) {
	if db.isOnline && db.Session != nil {
		return db.getUserChatSessionsFromScylla(userID)
	}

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

func (db *ScyllaDB) getUserChatSessionsFromScylla(userID string) ([]models.ChatSession, error) {
	var sessions []models.ChatSession

	iter := db.Session.Query(
		`SELECT session_id, title, last_message, is_pinned, category, updated_at FROM chat_sessions WHERE user_id = ?`,
		userID,
	).Iter()

	var session models.ChatSession
	var lastMessage *string
	var isPinned *bool
	var category *string
	for iter.Scan(&session.ID, &session.Title, &lastMessage, &isPinned, &category, &session.LastUpdated) {
		session.UserID = userID
		if lastMessage != nil {
			session.LastMessage = *lastMessage
		}
		if isPinned != nil {
			session.IsPinned = *isPinned
		}
		if category != nil {
			session.Category = *category
		}

		messages, err := db.getSessionMessagesFromScylla(session.ID)
		if err != nil {
			_ = iter.Close()
			return nil, err
		}
		session.Messages = messages
		sessions = append(sessions, session)
		session = models.ChatSession{}
		lastMessage = nil
		isPinned = nil
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}

	sort.Slice(sessions, func(i, j int) bool {
		return sessions[i].LastUpdated.After(sessions[j].LastUpdated)
	})
	return sessions, nil
}

func (db *ScyllaDB) getSessionMessagesFromScylla(sessionID string) ([]models.ChatMessage, error) {
	var messages []models.ChatMessage

	iter := db.Session.Query(
		`SELECT session_id, timestamp, message_id, role, content FROM chat_messages WHERE session_id = ?`,
		sessionID,
	).Iter()

	var msg models.ChatMessage
	for iter.Scan(&msg.SessionID, &msg.Timestamp, &msg.ID, &msg.Role, &msg.Content) {
		messages = append(messages, msg)
		msg = models.ChatMessage{}
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}
	return messages, nil
}

// DeleteChatSession deletes a chat session and its messages
func (db *ScyllaDB) DeleteChatSession(userID, sessionID string) error {
	db.mu.Lock()
	defer db.mu.Unlock()

	if userSessionsMap := db.fallbackSessions[userID]; userSessionsMap != nil {
		delete(userSessionsMap, sessionID)
	}
	delete(db.fallbackMessages, sessionID)

	if !db.isOnline || db.Session == nil {
		return nil
	}

	iter := db.Session.Query(
		`SELECT session_id, updated_at FROM chat_sessions WHERE user_id = ?`, userID,
	).Iter()

	var existingID string
	var existingUpdated time.Time
	var errs []string
	for iter.Scan(&existingID, &existingUpdated) {
		if existingID != sessionID {
			continue
		}
		if err := db.Session.Query(
			`DELETE FROM chat_sessions WHERE user_id = ? AND updated_at = ? AND session_id = ?`,
			userID, existingUpdated, sessionID,
		).Exec(); err != nil {
			errs = append(errs, err.Error())
		}
	}
	if err := iter.Close(); err != nil {
		errs = append(errs, err.Error())
	}
	if err := db.Session.Query(`DELETE FROM chat_messages WHERE session_id = ?`, sessionID).Exec(); err != nil {
		errs = append(errs, err.Error())
	}
	if len(errs) > 0 {
		return errors.New(strings.Join(errs, "; "))
	}
	return nil
}
