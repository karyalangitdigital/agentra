# 🚀 Agentra Backend — Go + Redis 7 + ScyllaDB + Apache Kafka

Backend API performa tinggi untuk aplikasi **Agentra AI** berbasis **Golang 1.22 (Gin Framework)**, **Redis 7 (LRU Prompt & Session Cache)**, **ScyllaDB (NoSQL Message Persistence)**, dan **Apache Kafka (Event-Driven Streaming Broker)**.

---

## 📁 Arsitektur Layanan

```text
[Flutter Client (Web/Mobile/Desktop)]
               │
        (HTTP REST / SSE)
               ▼
      [Golang API Server :8080]
       ├── (Hybrid Auth Middleware)
       ├── (Prompt Semantic Cache) ──► [Redis 7 In-Memory :6379]
       ├── (Event Publisher)       ──► [Apache Kafka KRaft :9092]
       │                                     │
       │                              (Async Worker Consumer)
       │                                     ▼
       └── (Direct Session Queries) ──► [ScyllaDB NoSQL :9042]
```

---

## 🐳 Daftar Container Docker

| Service | Container Name | Port | Deskripsi |
| :--- | :--- | :--- | :--- |
| **Backend API** | `agentra_backend` | `8080:8080` | Golang Gin REST API & SSE Streaming |
| **Cache & Sessions** | `agentra_redis` | `6379:6379` | Redis 7 Alpine dengan auto-eviction LRU |
| **Event Queue** | `agentra_kafka` | `9092:9092` | Apache Kafka (KRaft mode high-throughput) |
| **Database** | `agentra_scylladb` | `9042:9042` | ScyllaDB NoSQL native Cassandra CQL engine |

---

## 🛠️ Menjalankan Backend

### Lewat Root Orchestrator (Satu-Klik):
Jalankan file [start_dev.bat](file:///c:/Agentra/start_dev.bat) atau [start_dev.ps1](file:///c:/Agentra/start_dev.ps1) di root direktori.

### Lewat Docker Compose:
```bash
# Di direktori root:
docker compose up -d
```

### Menjalankan Backend Go Secara Mandiri:
```powershell
cd server
go run cmd/api/main.go
```

---

## 🩺 Cek Status Kesehatan API
Endpoint verifikasi kesiapan layanan: `GET http://localhost:8080/health`
```json
{
  "cache": "Redis",
  "database": "ScyllaDB",
  "queue": "Apache Kafka",
  "service": "Chatia AI Backend (Go + Redis + ScyllaDB + Apache Kafka)",
  "status": "ok",
  "version": "1.0.0"
}
```
