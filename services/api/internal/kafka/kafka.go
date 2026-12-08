package kafka

import (
	"context"
	"encoding/json"
	"log"
	"time"

	"agentra/services/api/internal/domain"

	"github.com/segmentio/kafka-go"
)

const (
	TopicChatMessages = "chat-messages"
)

type KafkaClient struct {
	writer   *kafka.Writer
	brokers  []string
	isOnline bool
}

// NewKafkaClient initializes the Kafka producer
func NewKafkaClient(brokers []string) *KafkaClient {
	client := &KafkaClient{
		brokers:  brokers,
		isOnline: true,
	}

	client.writer = &kafka.Writer{
		Addr:         kafka.TCP(brokers...),
		Topic:        TopicChatMessages,
		Balancer:     &kafka.LeastBytes{},
		BatchTimeout: 10 * time.Millisecond,
		Async:        true,
	}

	log.Printf("🚀 [Kafka] Producer initialized for topic '%s' on brokers: %v", TopicChatMessages, brokers)
	return client
}

// PublishChatMessage sends a message event to Kafka topic
func (k *KafkaClient) PublishChatMessage(ctx context.Context, msg domain.ChatMessage) error {
	if k == nil || k.writer == nil {
		return nil
	}

	bytes, err := json.Marshal(msg)
	if err != nil {
		return err
	}

	return k.writer.WriteMessages(ctx, kafka.Message{
		Key:   []byte(msg.SessionID),
		Value: bytes,
		Time:  time.Now(),
	})
}

func (k *KafkaClient) Close() {
	if k.writer != nil {
		_ = k.writer.Close()
	}
}

// StartChatMessageConsumer runs a background worker consuming from Kafka and persisting to ScyllaDB
func StartChatMessageConsumer(ctx context.Context, brokers []string, sessionRepo domain.SessionRepository) {
	reader := kafka.NewReader(kafka.ReaderConfig{
		Brokers:        brokers,
		Topic:          TopicChatMessages,
		GroupID:        "chatia-scylla-writers",
		MinBytes:       10e3, // 10KB
		MaxBytes:       10e6, // 10MB
		CommitInterval: time.Second,
		StartOffset:    kafka.LastOffset,
	})
	defer reader.Close()

	log.Printf("📥 [Kafka Worker] Background Consumer started for topic '%s' -> Saving to ScyllaDB", TopicChatMessages)

	for {
		select {
		case <-ctx.Done():
			log.Println("🛑 [Kafka Worker] Stopping consumer...")
			return
		default:
			m, err := reader.FetchMessage(ctx)
			if err != nil {
				if ctx.Err() != nil {
					return
				}
				time.Sleep(500 * time.Millisecond)
				continue
			}

			var msg domain.ChatMessage
			if err := json.Unmarshal(m.Value, &msg); err == nil {
				// Persist message asynchronously to ScyllaDB via repository
				if err := sessionRepo.AddMessage(msg.SessionID, &msg); err != nil {
					log.Printf("⚠️ [Kafka Worker] Error persisting to ScyllaDB: %v", err)
				}
			}

			_ = reader.CommitMessages(ctx, m)
		}
	}
}

