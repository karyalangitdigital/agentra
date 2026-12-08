package repository

import (
	"errors"
	"log"
	"sync"
	"time"

	"agentra/services/api/internal/domain"
	"github.com/gocql/gocql"
	"github.com/google/uuid"
)

// ScyllaUserRepository implements domain.UserRepository using ScyllaDB
type ScyllaUserRepository struct {
	session    *gocql.Session
	fallback   map[string]*domain.User
	mu         sync.RWMutex
	isOnline   bool
}

func NewScyllaUserRepository(hosts []string, keyspace string) *ScyllaUserRepository {
	r := &ScyllaUserRepository{
		fallback: make(map[string]*domain.User),
		isOnline: false,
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
		log.Printf("⚠️  [ScyllaDB User] Could not connect: %v. Using in-memory fallback.", err)
		return r
	}

	r.session = session
	r.isOnline = true
	log.Printf("✅ [ScyllaDB User] Connected to ScyllaDB on %v, keyspace: %s", hosts, keyspace)
	return r
}

func (r *ScyllaUserRepository) Create(user *domain.User) error {
	if user.ID == "" {
		user.ID = uuid.New().String()
	}
	if user.CreatedAt.IsZero() {
		user.CreatedAt = time.Now()
	}
	user.UpdatedAt = time.Now()

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallback[user.Email] = user
		return nil
	}

	query := `INSERT INTO users (email, id, name, password_hash, phone_number, avatar_url, plan, selected_model, created_at, updated_at)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
	return r.session.Query(query,
		user.Email, user.ID, user.Name, user.PasswordHash,
		user.PhoneNumber, user.AvatarURL, user.Plan, user.SelectedModel,
		user.CreatedAt, user.UpdatedAt,
	).Exec()
}

func (r *ScyllaUserRepository) GetByID(id string) (*domain.User, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		for _, u := range r.fallback {
			if u.ID == id {
				return u, nil
			}
		}
		return nil, errors.New("user not found")
	}

	var user domain.User
	query := `SELECT email, id, name, password_hash, phone_number, avatar_url, plan, selected_model, created_at, updated_at
	          FROM users WHERE id = ? LIMIT 1`
	err := r.session.Query(query, id).Scan(
		&user.Email, &user.ID, &user.Name, &user.PasswordHash,
		&user.PhoneNumber, &user.AvatarURL, &user.Plan, &user.SelectedModel,
		&user.CreatedAt, &user.UpdatedAt,
	)
	if err != nil {
		return nil, err
	}
	return &user, nil
}

func (r *ScyllaUserRepository) GetByEmail(email string) (*domain.User, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		user, exists := r.fallback[email]
		if !exists {
			return nil, errors.New("user not found")
		}
		return user, nil
	}

	var user domain.User
	query := `SELECT email, id, name, password_hash, phone_number, avatar_url, plan, selected_model, created_at, updated_at
	          FROM users WHERE email = ? LIMIT 1`
	err := r.session.Query(query, email).Scan(
		&user.Email, &user.ID, &user.Name, &user.PasswordHash,
		&user.PhoneNumber, &user.AvatarURL, &user.Plan, &user.SelectedModel,
		&user.CreatedAt, &user.UpdatedAt,
	)
	if err != nil {
		return nil, err
	}
	return &user, nil
}

func (r *ScyllaUserRepository) Update(user *domain.User) error {
	user.UpdatedAt = time.Now()

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallback[user.Email] = user
		return nil
	}

	query := `UPDATE users SET name = ?, password_hash = ?, phone_number = ?, avatar_url = ?, plan = ?, selected_model = ?, updated_at = ?
	          WHERE email = ?`
	return r.session.Query(query,
		user.Name, user.PasswordHash, user.PhoneNumber, user.AvatarURL,
		user.Plan, user.SelectedModel, user.UpdatedAt, user.Email,
	).Exec()
}

func (r *ScyllaUserRepository) Delete(id string) error {
	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		for email, u := range r.fallback {
			if u.ID == id {
				delete(r.fallback, email)
				return nil
			}
		}
		return errors.New("user not found")
	}

	// First get email from ID
	var email string
	query := `SELECT email FROM users WHERE id = ? LIMIT 1`
	if err := r.session.Query(query, id).Scan(&email); err != nil {
		return err
	}

	query = `DELETE FROM users WHERE email = ?`
	return r.session.Query(query, email).Exec()
}