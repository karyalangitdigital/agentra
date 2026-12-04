package database

import (
	"encoding/json"
	"testing"
	"time"

	"chatai-backend/internal/models"
)

// newFallbackDB builds a client that never touches a real ScyllaDB cluster.
func newFallbackDB() *ScyllaDB {
	return &ScyllaDB{
		fallbackUsers:    make(map[string]models.User),
		fallbackMessages: make(map[string][]models.ChatMessage),
		fallbackSessions: make(map[string]map[string]models.ChatSession),
	}
}

func TestChatSessionRoundTrip(t *testing.T) {
	db := newFallbackDB()
	now := time.Now().UTC().Truncate(time.Second)

	session := models.ChatSession{
		ID:          "s1",
		UserID:      "user@example.com",
		Title:       "Halo",
		LastMessage: "hai",
		LastUpdated: now,
		IsPinned:    true,
		Category:    "General",
		Messages: []models.ChatMessage{
			{ID: "m1", Role: "user", Content: "hi", Timestamp: now},
			{ID: "m2", Role: "assistant", Content: "hai", Timestamp: now.Add(time.Second)},
		},
	}

	if err := db.SaveChatSession(session); err != nil {
		t.Fatalf("SaveChatSession: %v", err)
	}

	sessions, err := db.GetUserChatSessions(session.UserID)
	if err != nil {
		t.Fatalf("GetUserChatSessions: %v", err)
	}
	if len(sessions) != 1 {
		t.Fatalf("expected 1 session, got %d", len(sessions))
	}
	got := sessions[0]
	if got.Title != session.Title || got.Category != session.Category || !got.IsPinned {
		t.Fatalf("session fields lost: %+v", got)
	}
	if len(got.Messages) != len(session.Messages) {
		t.Fatalf("expected %d messages, got %d", len(session.Messages), len(got.Messages))
	}

	// Saving again must update in place, not duplicate.
	session.Title = "Halo 2"
	if err := db.SaveChatSession(session); err != nil {
		t.Fatalf("SaveChatSession update: %v", err)
	}
	sessions, _ = db.GetUserChatSessions(session.UserID)
	if len(sessions) != 1 || sessions[0].Title != "Halo 2" {
		t.Fatalf("session was not updated in place: %+v", sessions)
	}
}

func TestDeleteChatSessionRemovesSessionAndMessages(t *testing.T) {
	db := newFallbackDB()
	session := models.ChatSession{
		ID:          "s2",
		UserID:      "user@example.com",
		LastUpdated: time.Now().UTC(),
		Messages:    []models.ChatMessage{{ID: "m1", Role: "user", Content: "hi"}},
	}
	if err := db.SaveChatSession(session); err != nil {
		t.Fatalf("SaveChatSession: %v", err)
	}

	if err := db.DeleteChatSession(session.UserID, session.ID); err != nil {
		t.Fatalf("DeleteChatSession: %v", err)
	}

	sessions, err := db.GetUserChatSessions(session.UserID)
	if err != nil {
		t.Fatalf("GetUserChatSessions: %v", err)
	}
	if len(sessions) != 0 {
		t.Fatalf("expected no sessions after delete, got %d", len(sessions))
	}
}

func TestChatMessageAcceptsClientFieldNames(t *testing.T) {
	// The Flutter client serialises messages as {"text": ..., "sender": "ai"}.
	var msg models.ChatMessage
	raw := []byte(`{"id":"m1","text":"hello","sender":"ai","timestamp":"2026-12-04T10:00:00Z"}`)
	if err := json.Unmarshal(raw, &msg); err != nil {
		t.Fatalf("unmarshal: %v", err)
	}
	if msg.Content != "hello" {
		t.Fatalf("expected text to map onto content, got %q", msg.Content)
	}
	if msg.Role != "assistant" {
		t.Fatalf("expected sender \"ai\" to map onto role \"assistant\", got %q", msg.Role)
	}

	out, err := json.Marshal(msg)
	if err != nil {
		t.Fatalf("marshal: %v", err)
	}
	var round struct {
		Text   string `json:"text"`
		Sender string `json:"sender"`
	}
	if err := json.Unmarshal(out, &round); err != nil {
		t.Fatalf("unmarshal output: %v", err)
	}
	if round.Text != "hello" || round.Sender != "ai" {
		t.Fatalf("output is not client-compatible: %s", out)
	}
}