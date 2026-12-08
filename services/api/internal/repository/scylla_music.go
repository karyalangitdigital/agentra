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

// ScyllaMusicRepository implements domain.MusicRepository using ScyllaDB
type ScyllaMusicRepository struct {
	session  *gocql.Session
	fallback map[string]*domain.Music // id -> music
	mu       sync.RWMutex
	isOnline bool
}

func NewScyllaMusicRepository(hosts []string, keyspace string) *ScyllaMusicRepository {
	r := &ScyllaMusicRepository{
		fallback: make(map[string]*domain.Music),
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
		log.Printf("⚠️  [ScyllaDB Music] Could not connect: %v. Using in-memory fallback.", err)
		return r
	}

	r.session = session
	r.isOnline = true
	log.Printf("✅ [ScyllaDB Music] Connected to ScyllaDB on %v, keyspace: %s", hosts, keyspace)
	return r
}

func (r *ScyllaMusicRepository) Create(music *domain.Music) error {
	if music.ID == "" {
		music.ID = uuid.New().String()
	}
	if music.CreatedAt.IsZero() {
		music.CreatedAt = time.Now()
	}

	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		r.fallback[music.ID] = music
		return nil
	}

	query := `INSERT INTO music (id, user_id, prompt, title, tags, lyrics, duration, audio_url, image_url, model_name, status, created_at)
	          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
	return r.session.Query(query,
		music.ID, music.UserID, music.Prompt, music.Title, music.Tags,
		music.Lyrics, music.Duration, music.AudioURL, music.ImageURL,
		music.ModelName, music.Status, music.CreatedAt,
	).Exec()
}

func (r *ScyllaMusicRepository) GetByID(id string) (*domain.Music, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		music, exists := r.fallback[id]
		if !exists {
			return nil, errors.New("music not found")
		}
		return music, nil
	}

	var music domain.Music
	query := `SELECT id, user_id, prompt, title, tags, lyrics, duration, audio_url, image_url, model_name, status, created_at
	          FROM music WHERE id = ? LIMIT 1`
	err := r.session.Query(query, id).Scan(
		&music.ID, &music.UserID, &music.Prompt, &music.Title, &music.Tags,
		&music.Lyrics, &music.Duration, &music.AudioURL, &music.ImageURL,
		&music.ModelName, &music.Status, &music.CreatedAt,
	)
	if err != nil {
		return nil, err
	}
	return &music, nil
}

func (r *ScyllaMusicRepository) GetByUserID(userID string, limit, offset int) ([]*domain.Music, error) {
	if !r.isOnline || r.session == nil {
		r.mu.RLock()
		defer r.mu.RUnlock()
		var musicList []*domain.Music
		for _, m := range r.fallback {
			if m.UserID == userID {
				musicList = append(musicList, m)
			}
		}
		if offset >= len(musicList) {
			return []*domain.Music{}, nil
		}
		end := offset + limit
		if end > len(musicList) {
			end = len(musicList)
		}
		return musicList[offset:end], nil
	}

	var musicList []*domain.Music
	iter := r.session.Query(
		`SELECT id, user_id, prompt, title, tags, lyrics, duration, audio_url, image_url, model_name, status, created_at FROM music WHERE user_id = ?`,
		userID,
	).Iter()

	var music domain.Music
	for iter.Scan(
		&music.ID, &music.UserID, &music.Prompt, &music.Title, &music.Tags,
		&music.Lyrics, &music.Duration, &music.AudioURL, &music.ImageURL,
		&music.ModelName, &music.Status, &music.CreatedAt,
	) {
		musicList = append(musicList, &music)
		music = domain.Music{}
	}
	if err := iter.Close(); err != nil {
		return nil, err
	}
	if offset >= len(musicList) {
		return []*domain.Music{}, nil
	}
	end := offset + limit
	if end > len(musicList) {
		end = len(musicList)
	}
	return musicList[offset:end], nil
}

func (r *ScyllaMusicRepository) Delete(id string) error {
	if !r.isOnline || r.session == nil {
		r.mu.Lock()
		defer r.mu.Unlock()
		delete(r.fallback, id)
		return nil
	}

	query := `DELETE FROM music WHERE id = ?`
	return r.session.Query(query, id).Exec()
}