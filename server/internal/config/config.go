package config

import (
	"os"
	"strings"

	"github.com/joho/godotenv"
)

type Config struct {
	Port               string
	GinMode            string
	JWTSecret          string
	JWTExpirationHours int
	DeepInfraAPIKey    string
	DefaultAIModel     string
	AIBaseURL          string
	TogetherAPIKey     string
	TogetherImageModel string
	KieAPIKey          string
	KieSunoModel       string
	ScyllaHosts        []string
	ScyllaKeyspace     string
	KafkaBrokers       []string
	RedisAddr          string
	RedisPassword      string
}

func LoadConfig() *Config {
	_ = godotenv.Load()

	port := getEnv("PORT", "8080")
	ginMode := getEnv("GIN_MODE", "debug")
	jwtSecret := getEnv("JWT_SECRET", "super_secret_jwt_key_chatia_ai_2026_change_in_production")
	deepInfraKey := getEnv("DEEPINFRA_API_KEY", "")
	defaultModel := getEnv("DEFAULT_AI_MODEL", "google/gemma-3-27b-it")
	aiBaseURL := getEnv("AI_API_BASE_URL", "https://api.deepinfra.com/v1/openai")
	togetherKey := getEnv("TOGETHER_API_KEY", "")
	togetherImageModel := getEnv("TOGETHER_IMAGE_MODEL", "Rundiffusion/Juggernaut-Lightning-Flux")
	kieKey := getEnv("KIE_API_KEY", "")
	kieSunoModel := getEnv("KIE_SUNO_MODEL", "V6")
	scyllaHostsRaw := getEnv("SCYLLA_HOSTS", "127.0.0.1")
	scyllaKeyspace := getEnv("SCYLLA_KEYSPACE", "chatai")
	kafkaBrokersRaw := getEnv("KAFKA_BROKERS", "127.0.0.1:9092")
	redisAddr := getEnv("REDIS_ADDR", "127.0.0.1:6379")
	redisPassword := getEnv("REDIS_PASSWORD", "")

	var scyllaHosts []string
	for _, h := range strings.Split(scyllaHostsRaw, ",") {
		if trimmed := strings.TrimSpace(h); trimmed != "" {
			scyllaHosts = append(scyllaHosts, trimmed)
		}
	}

	var kafkaBrokers []string
	for _, b := range strings.Split(kafkaBrokersRaw, ",") {
		if trimmed := strings.TrimSpace(b); trimmed != "" {
			kafkaBrokers = append(kafkaBrokers, trimmed)
		}
	}

	return &Config{
		Port:               port,
		GinMode:            ginMode,
		JWTSecret:          jwtSecret,
		JWTExpirationHours: 72,
		DeepInfraAPIKey:    deepInfraKey,
		DefaultAIModel:     defaultModel,
		AIBaseURL:          aiBaseURL,
		TogetherAPIKey:     togetherKey,
		TogetherImageModel: togetherImageModel,
		KieAPIKey:          kieKey,
		KieSunoModel:       kieSunoModel,
		ScyllaHosts:        scyllaHosts,
		ScyllaKeyspace:     scyllaKeyspace,
		KafkaBrokers:       kafkaBrokers,
		RedisAddr:          redisAddr,
		RedisPassword:      redisPassword,
	}
}

func getEnv(key, fallback string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return fallback
}
