package main

import (
	"fmt"
	"log"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"github.com/gocql/gocql"
)

func main() {
	if len(os.Args) < 2 {
		fmt.Println("Usage: migrate <command> [args...]")
		fmt.Println("Commands:")
		fmt.Println("  up [version]    - Run all pending migrations (or up to version)")
		fmt.Println("  down <version>  - Rollback a specific migration (not implemented)")
		fmt.Println("  status          - Show migration status")
		fmt.Println("  create <name>   - Create a new migration file")
		os.Exit(1)
	}

	command := os.Args[1]

	hosts := getEnv("SCYLLA_HOSTS", "127.0.0.1:9042")
	keyspace := getEnv("SCYLLA_KEYSPACE", "chatai")

	cluster := gocql.NewCluster(strings.Split(hosts, ",")...)
	cluster.Keyspace = keyspace
	cluster.Consistency = gocql.Quorum

	session, err := cluster.CreateSession()
	if err != nil {
		log.Fatalf("Failed to connect to ScyllaDB: %v", err)
	}
	defer session.Close()

	migrationsDir := filepath.Join("database", "migrations")

	switch command {
	case "up":
		var targetVersion string
		if len(os.Args) > 2 {
			targetVersion = os.Args[2]
		}
		if err := runMigrationsUp(session, migrationsDir, targetVersion); err != nil {
			log.Fatalf("Migration failed: %v", err)
		}
		fmt.Println("Migrations completed successfully")
	case "down":
		if len(os.Args) < 3 {
			log.Fatal("Usage: migrate down <version>")
		}
		fmt.Println("Rollback not implemented yet")
	case "status":
		if err := showMigrationStatus(session, migrationsDir); err != nil {
			log.Fatalf("Status check failed: %v", err)
		}
	case "create":
		if len(os.Args) < 3 {
			log.Fatal("Usage: migrate create <name>")
		}
		if err := createMigration(migrationsDir, os.Args[2]); err != nil {
			log.Fatalf("Create migration failed: %v", err)
		}
	default:
		log.Fatalf("Unknown command: %s", command)
	}
}

func runMigrationsUp(session *gocql.Session, migrationsDir, targetVersion string) error {
	// Create schema_migrations table if not exists
	if err := session.Query(`
		CREATE TABLE IF NOT EXISTS chatai.schema_migrations (
			version text PRIMARY KEY,
			applied_at timestamp
		)
	`).Exec(); err != nil {
		return fmt.Errorf("failed to create schema_migrations table: %w", err)
	}

	// Get applied migrations
	applied := make(map[string]bool)
	iter := session.Query("SELECT version FROM chatai.schema_migrations").Iter()
	var version string
	for iter.Scan(&version) {
		applied[version] = true
	}
	if err := iter.Close(); err != nil {
		return fmt.Errorf("failed to read applied migrations: %w", err)
	}

	// Read migration files
	files, err := filepath.Glob(filepath.Join(migrationsDir, "*.cql"))
	if err != nil {
		return fmt.Errorf("failed to read migration files: %w", err)
	}
	sort.Strings(files)

	for _, file := range files {
		base := filepath.Base(file)
		ver := strings.TrimSuffix(base, ".cql")
		ver = strings.TrimPrefix(ver, filepath.Base(migrationsDir)+"_")

		// Check if we've reached target version
		if targetVersion != "" && ver > targetVersion {
			break
		}

		if applied[ver] {
			fmt.Printf("  %s - already applied\n", ver)
			continue
		}

		fmt.Printf("Applying %s... ", ver)
		content, err := os.ReadFile(file)
		if err != nil {
			return fmt.Errorf("failed to read migration file %s: %w", file, err)
		}

		// Execute migration statements
		statements := parseCQLStatements(string(content))
		for _, stmt := range statements {
			stmt = strings.TrimSpace(stmt)
			if stmt == "" || strings.HasPrefix(stmt, "--") {
				continue
			}
			if err := session.Query(stmt).Exec(); err != nil {
				return fmt.Errorf("failed to execute statement in %s: %w\nStatement: %s", ver, err, stmt)
			}
		}

		// Record migration as applied
		if err := session.Query(
			"INSERT INTO chatai.schema_migrations (version, applied_at) VALUES (?, toTimestamp(now()))",
			ver,
		).Exec(); err != nil {
			return fmt.Errorf("failed to record migration %s: %w", ver, err)
		}

		fmt.Println("done")
	}

	return nil
}

func showMigrationStatus(session *gocql.Session, migrationsDir string) error {
	// Create schema_migrations table if not exists
	if err := session.Query(`
		CREATE TABLE IF NOT EXISTS chatai.schema_migrations (
			version text PRIMARY KEY,
			applied_at timestamp
		)
	`).Exec(); err != nil {
		return fmt.Errorf("failed to create schema_migrations table: %w", err)
	}

	// Get applied migrations
	applied := make(map[string]time.Time)
	iter := session.Query("SELECT version, applied_at FROM chatai.schema_migrations").Iter()
	var ver string
	var appliedAt time.Time
	for iter.Scan(&ver, &appliedAt) {
		applied[ver] = appliedAt
	}
	if err := iter.Close(); err != nil {
		return fmt.Errorf("failed to read applied migrations: %w", err)
	}

	// Read migration files
	files, err := filepath.Glob(filepath.Join(migrationsDir, "*.cql"))
	if err != nil {
		return fmt.Errorf("failed to read migration files: %w", err)
	}
	sort.Strings(files)

	fmt.Println("Migration Status:")
	fmt.Println("-----------------")
	for _, file := range files {
		base := filepath.Base(file)
		ver := strings.TrimSuffix(base, ".cql")
		if appliedAt, ok := applied[ver]; ok {
			fmt.Printf("  ✓ %s - applied at %s\n", ver, appliedAt.Format("2006-01-02 15:04:05"))
		} else {
			fmt.Printf("  ✗ %s - pending\n", ver)
		}
	}

	return nil
}

func createMigration(migrationsDir, name string) error {
	timestamp := time.Now().Format("20060102150405")
	filename := fmt.Sprintf("%s_%s.cql", timestamp, strings.ToLower(strings.ReplaceAll(name, " ", "_")))
	path := filepath.Join(migrationsDir, filename)

	template := fmt.Sprintf("-- ==========================================================\n--  Chatia AI - ScyllaDB migration: %s\n-- ==========================================================\n\n-- Write your CQL statements here\n", name)

	if err := os.WriteFile(path, []byte(template), 0644); err != nil {
		return err
	}

	fmt.Printf("Created migration: %s\n", path)
	return nil
}

func parseCQLStatements(content string) []string {
	// Split by semicolon, but handle multi-line statements
	var statements []string
	var current strings.Builder
	inSingleQuote := false
	inDoubleQuote := false

	for _, r := range content {
		switch r {
		case '\'':
			if !inDoubleQuote {
				inSingleQuote = !inSingleQuote
			}
		case '"':
			if !inSingleQuote {
				inDoubleQuote = !inDoubleQuote
			}
		case ';':
			if !inSingleQuote && !inDoubleQuote {
				statements = append(statements, current.String())
				current.Reset()
				continue
			}
		}
		current.WriteRune(r)
	}

	if current.Len() > 0 {
		statements = append(statements, current.String())
	}

	return statements
}

func getEnv(key, fallback string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return fallback
}