package storage

import (
	"context"
	"io"
	"time"
)

// ObjectStorage defines the interface for object storage operations
type ObjectStorage interface {
	// Upload uploads an object to storage
	Upload(ctx context.Context, key string, reader io.Reader, size int64, contentType string) error

	// Download downloads an object from storage
	Download(ctx context.Context, key string) (io.ReadCloser, error)

	// Delete deletes an object from storage
	Delete(ctx context.Context, key string) error

	// GetPresignedURL generates a presigned URL for an object
	GetPresignedURL(ctx context.Context, key string, expiration time.Duration) (string, error)

	// GetPresignedUploadURL generates a presigned URL for uploading
	GetPresignedUploadURL(ctx context.Context, key string, contentType string, expiration time.Duration) (string, error)

	// Exists checks if an object exists
	Exists(ctx context.Context, key string) (bool, error)

	// GetMetadata returns object metadata
	GetMetadata(ctx context.Context, key string) (*ObjectMetadata, error)
}

// ObjectMetadata holds metadata about a stored object
type ObjectMetadata struct {
	Key          string
	Size         int64
	ContentType  string
	LastModified time.Time
	ETag         string
}

// StorageConfig holds configuration for storage backends
type StorageConfig struct {
	Provider string // "s3", "minio", "local"
	Region   string
	Bucket   string
	Endpoint string // For MinIO/local
	AccessKey string
	SecretKey string
	UseSSL    bool
}