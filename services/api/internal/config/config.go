package config

import (
	"os"
	"strings"

	"github.com/joho/godotenv"
)

type Config struct {
	Port                       string
	GinMode                    string
	AppName                    string
	JWTSecret                  string
	JWTAccessExpirationMinutes int
	JWTRefreshExpirationDays   int
	JWTExpirationHours         int
	DeepInfraAPIKey            string
	DefaultAIModel             string
	AIBaseURL                  string
	TogetherAPIKey             string
	TogetherImageModel         string
	KieAPIKey                  string
	KieSunoModel               string
	ScyllaHosts                []string
	ScyllaPort                 int
	ScyllaKeyspace             string
	ScyllaUsername             string
	ScyllaPassword             string
	KafkaBrokers               []string
	KafkaClientID              string
	KafkaConsumerGroup         string
	RedisAddr                  string
	RedisPassword              string
	RedisDB                    int
	StorageProvider            string
	StorageEndpoint            string
	StorageAccessKey           string
	StorageSecretKey           string
	StorageBucket              string
	StorageRegion              string
	StorageUseSSL              bool
	S3Endpoint                 string
	S3AccessKey                string
	S3SecretKey                string
	S3Bucket                   string
	S3Region                   string
	S3UseSSL                   bool
	FirebaseProjectID          string
	FirebasePrivateKeyID       string
	FirebasePrivateKey         string
	FirebaseClientEmail        string
	FirebaseClientID           string
	FirebaseAuthURI            string
	FirebaseTokenURI           string
	APIBaseURL                 string
	WSBaseURL                  string
	EnableAIImageGeneration    bool
	EnableAIMusicGeneration    bool
	EnableWebSearch            bool
	EnableVoiceSTT             bool
	EnableVoiceTTS             bool
}

func LoadConfig() *Config {
	_ = godotenv.Load()

	port := getEnv("PORT", "8080")
	ginMode := getEnv("GIN_MODE", "debug")
	appName := getEnv("APP_NAME", "Agentra AI Backend")
	jwtSecret := getEnv("JWT_SECRET", "replace_with_strong_random_secret_min_32_chars")
	jwtAccessExp := getEnvInt("JWT_ACCESS_EXPIRATION_MINUTES", 15)
	jwtRefreshExp := getEnvInt("JWT_REFRESH_EXPIRATION_DAYS", 7)
	jwtExpHours := getEnvInt("JWT_EXPIRATION_HOURS", 72)
	deepInfraKey := getEnv("DEEPINFRA_API_KEY", "")
	defaultModel := getEnv("DEFAULT_AI_MODEL", "google/gemma-3-27b-it")
	aiBaseURL := getEnv("AI_API_BASE_URL", "https://api.deepinfra.com/v1/openai")
	togetherKey := getEnv("TOGETHER_API_KEY", "")
	togetherImageModel := getEnv("TOGETHER_IMAGE_MODEL", "Rundiffusion/Juggernaut-Lightning-Flux")
	kieKey := getEnv("KIE_API_KEY", "")
	kieSunoModel := getEnv("KIE_SUNO_MODEL", "V6")
	scyllaHostsRaw := getEnv("SCYLLA_HOSTS", "127.0.0.1")
	scyllaPort := getEnvInt("SCYLLA_PORT", 9042)
	scyllaKeyspace := getEnv("SCYLLA_KEYSPACE", "chatai")
	scyllaUsername := getEnv("SCYLLA_USERNAME", "")
	scyllaPassword := getEnv("SCYLLA_PASSWORD", "")
	kafkaBrokersRaw := getEnv("KAFKA_BROKERS", "127.0.0.1:9092")
	kafkaClientID := getEnv("KAFKA_CLIENT_ID", "agentra-api")
	kafkaConsumerGroup := getEnv("KAFKA_CONSUMER_GROUP", "agentra-consumer")
	redisAddr := getEnv("REDIS_ADDR", "127.0.0.1:6379")
	redisPassword := getEnv("REDIS_PASSWORD", "")
	redisDB := getEnvInt("REDIS_DB", 0)
	storageProvider := getEnv("STORAGE_PROVIDER", "minio")
	storageEndpoint := getEnv("STORAGE_ENDPOINT", "http://127.0.0.1:9000")
	storageAccessKey := getEnv("STORAGE_ACCESS_KEY", "minioadmin")
	storageSecretKey := getEnv("STORAGE_SECRET_KEY", "minioadmin")
	storageBucket := getEnv("STORAGE_BUCKET", "agentra")
	storageRegion := getEnv("STORAGE_REGION", "us-east-1")
	storageUseSSL := getEnvBool("STORAGE_USE_SSL", false)
	s3Endpoint := getEnv("S3_ENDPOINT", "http://127.0.0.1:9000")
	s3AccessKey := getEnv("S3_ACCESS_KEY", "minioadmin")
	s3SecretKey := getEnv("S3_SECRET_KEY", "minioadmin")
	s3Bucket := getEnv("S3_BUCKET", "agentra-media")
	s3Region := getEnv("S3_REGION", "us-east-1")
	s3UseSSL := getEnvBool("S3_USE_SSL", false)
	firebaseProjectID := getEnv("FIREBASE_PROJECT_ID", "")
	firebasePrivateKeyID := getEnv("FIREBASE_PRIVATE_KEY_ID", "")
	firebasePrivateKey := getEnv("FIREBASE_PRIVATE_KEY", "")
	firebaseClientEmail := getEnv("FIREBASE_CLIENT_EMAIL", "")
	firebaseClientID := getEnv("FIREBASE_CLIENT_ID", "")
	firebaseAuthURI := getEnv("FIREBASE_AUTH_URI", "https://accounts.google.com/o/oauth2/auth")
	firebaseTokenURI := getEnv("FIREBASE_TOKEN_URI", "https://oauth2.googleapis.com/token")
	apiBaseURL := getEnv("API_BASE_URL", "http://localhost:8080/api/v1")
	wsBaseURL := getEnv("WS_BASE_URL", "ws://localhost:8080")
	enableAIImageGeneration := getEnvBool("ENABLE_AI_IMAGE_GENERATION", true)
	enableAIMusicGeneration := getEnvBool("ENABLE_AI_MUSIC_GENERATION", true)
	enableWebSearch := getEnvBool("ENABLE_WEB_SEARCH", true)
	enableVoiceSTT := getEnvBool("ENABLE_VOICE_STT", true)
	enableVoiceTTS := getEnvBool("ENABLE_VOICE_TTS", true)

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
		Port:                       port,
		GinMode:                    ginMode,
		AppName:                    appName,
		JWTSecret:                  jwtSecret,
		JWTAccessExpirationMinutes: jwtAccessExp,
		JWTRefreshExpirationDays:   jwtRefreshExp,
		JWTExpirationHours:         jwtExpHours,
		DeepInfraAPIKey:            deepInfraKey,
		DefaultAIModel:             defaultModel,
		AIBaseURL:                  aiBaseURL,
		TogetherAPIKey:             togetherKey,
		TogetherImageModel:         togetherImageModel,
		KieAPIKey:                  kieKey,
		KieSunoModel:               kieSunoModel,
		ScyllaHosts:                scyllaHosts,
		ScyllaPort:                 scyllaPort,
		ScyllaKeyspace:             scyllaKeyspace,
		ScyllaUsername:             scyllaUsername,
		ScyllaPassword:             scyllaPassword,
		KafkaBrokers:               kafkaBrokers,
		KafkaClientID:              kafkaClientID,
		KafkaConsumerGroup:         kafkaConsumerGroup,
		RedisAddr:                  redisAddr,
		RedisPassword:              redisPassword,
		RedisDB:                    redisDB,
		StorageProvider:            storageProvider,
		StorageEndpoint:            storageEndpoint,
		StorageAccessKey:           storageAccessKey,
		StorageSecretKey:           storageSecretKey,
		StorageBucket:              storageBucket,
		StorageRegion:              storageRegion,
		StorageUseSSL:              storageUseSSL,
		S3Endpoint:                 s3Endpoint,
		S3AccessKey:                s3AccessKey,
		S3SecretKey:                s3SecretKey,
		S3Bucket:                   s3Bucket,
		S3Region:                   s3Region,
		S3UseSSL:                   s3UseSSL,
		FirebaseProjectID:          firebaseProjectID,
		FirebasePrivateKeyID:       firebasePrivateKeyID,
		FirebasePrivateKey:         firebasePrivateKey,
		FirebaseClientEmail:        firebaseClientEmail,
		FirebaseClientID:           firebaseClientID,
		FirebaseAuthURI:            firebaseAuthURI,
		FirebaseTokenURI:           firebaseTokenURI,
		APIBaseURL:                 apiBaseURL,
		WSBaseURL:                  wsBaseURL,
		EnableAIImageGeneration:    enableAIImageGeneration,
		EnableAIMusicGeneration:    enableAIMusicGeneration,
		EnableWebSearch:            enableWebSearch,
		EnableVoiceSTT:             enableVoiceSTT,
		EnableVoiceTTS:             enableVoiceTTS,
	}
}

func getEnvInt(key string, fallback int) int {
	if val := os.Getenv(key); val != "" {
		var n int
		for _, c := range val {
			if c < '0' || c > '9' {
				return fallback
			}
			n = n*10 + int(c-'0')
		}
		return n
	}
	return fallback
}

func getEnvBool(key string, fallback bool) bool {
	if val := os.Getenv(key); val != "" {
		return val == "true" || val == "1" || val == "yes"
	}
	return fallback
}

func getEnv(key, fallback string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return fallback
}

