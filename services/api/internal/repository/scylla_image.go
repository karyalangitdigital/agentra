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

// ScyllaImageRepository implements domain.ImageRepository using ScyllaDB
type ScyllaImageRepository struct {
	session  *gocql.Session
	fallback map[string]*domain.Image // id -> image
	mu       sync.RWMutex
	isOnline bool
}

func NewScyllaImageRepository(hosts []string, keyspace string) *ScyllaImageRepository {
	r := &ScyllaImageRepository{
		fallback: make(map[string]*domain.Image),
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
		log.Printf("⚠️  [ScyllaDB Image] Could not connect: %v. Using in-memory fallback.", err)
		return r
	}

	r.session = session
	r.isOnline = true
	log.Printf("✅ [ScyllaDB Image] Connected to ScyllaDB on %v, keyspace: %s", hosts, keyspace)
	return r
}

func (r *ScyllaImageRepository) Create(image *domain.Image) error {
	if image.ID == "" {
		image.ID = uuid.New().String()
	}
	if image.CreatedAt.IsZero() {
		image.CreatedAt = time.Now()
	}

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallback[image.ID] = image
		return nil
	}

	query := `INSERT INTO images (id, user_id, prompt, model, image_url, width, height, steps, status, created_at)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
	return r.session.Query(query,
		image.ID, image.UserID, image.Prompt, image.Model,
		image.ImageURL, image.Width, image.Height, image.Steps,
		image.Status, image.CreatedAt,
	).Exec()
}

func (r *ScyllaImageRepository) GetByID(id string) (*domain.Image, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		image, exists := r.fallback[id]
		if !exists {
			return nil, errors.New("image not found")
		}
		return image, nil
	}

	var image domain.Image
	query := `SELECT id, user_id, prompt, model, image_url, width, height, steps, status, created_at
	          FROM images WHERE id = ? LIMIT 1`
	err := r.session.Query(query, id).Scan(
		&image.ID, &image.UserID, &image.Prompt, &image.Model,
		&image.ImageURL, &image.Width, &image.Height, &image.Steps,
		&image.Status, &image.CreatedAt,
	)
	if err != nil {
		return nil, err
	}
	return &image, nil
}

func (r *ScyllaImageRepository) GetByUserID(userID string, limit, offset int) ([]*domain.Image, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		var images []*domain.Image
		for _, img := range r.fallback {
			if img.UserID == userID {
				images = append(images, img)
			}
		}
		if offset >= len(images) {
			return []*domain.Image{}, nil
		}
		end := offset + limit
		if end > len(images) {
			end = len(images)
		}
		return images[offset:end], nil
	}

	var images []*domain.Image
	iter := r.session.Query(
		`SELECT id, user_id, prompt, model, image_url, width, height, steps, status, created_at FROM images WHERE user_id = ?`,
		userID,
	).Iter()

	var image domain.Image
	for iter.Scan(
		&image.ID, &image.UserID, &image.Prompt, &image.Model,
		&image.ImageURL, &image.Width, &image.Height, &image.Steps,
		&image.Status, &image.CreatedAt,
	) {
		images = append(images, &image)
		image = domain.Image{}
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}
	if offset >= len(images) {
		return []*domain.Image{}, nil
	}
	end := offset + limit
	if end > len(images) {
		end = len(images)
	}
	return images[offset:end], nil
}

func (r *ScyllaImageRepository) Delete(id string) error {
	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		delete(r.fallback, id)
		return nil
	}

	query := `DELETE FROM images WHERE id = ?`
	return r.session.Query(query, id).Exec()
}