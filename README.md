# Agentra AI — Enterprise Multi-Modal AI Ecosystem

<p align="left">
  <img src="https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square" alt="License" />
  <img src="https://img.shields.io/badge/Google_Play-Available-34A853?style=flat-square&logo=googleplay&logoColor=white" alt="Google Play" />
  <img src="https://img.shields.io/badge/Flutter-3.50.1-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Go-1.22-00ADD8?style=flat-square&logo=go&logoColor=white" alt="Go" />
  <img src="https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white" alt="Docker" />
  <img src="https://img.shields.io/badge/ScyllaDB-NoSQL-4A56E2?style=flat-square" alt="ScyllaDB" />
  <img src="https://img.shields.io/badge/Kafka-KRaft-231F20?style=flat-square&logo=apachekafka&logoColor=white" alt="Kafka" />
  <img src="https://img.shields.io/badge/Redis-7-DC382D?style=flat-square&logo=redis&logoColor=white" alt="Redis" />
  <img src="https://img.shields.io/badge/Tests-Passing-brightgreen?style=flat-square" alt="Tests" />
  <img src="https://img.shields.io/badge/Analysis-Clean-brightgreen?style=flat-square" alt="Analysis" />
</p>

Agentra adalah platform kecerdasan buatan (*AI Companion & Multi-Modal Assistant*) berperforma tinggi dengan arsitektur **Enterprise Hybrid Full-Stack**:
* **Frontend**: Flutter 3.50.1 Multi-Platform (Android Native, Web, Windows Desktop) dengan antarmuka elegan, micro-animation halus, dan multi-bahasa dinamis.
* **Backend API**: Golang 1.22 (Gin Web Framework) dengan Server-Sent Events (SSE) streaming dan rate limiter.
* **Cache & Memory**: Redis 7 Alpine untuk prompt caching semantik dan manajemen sesi cepat.
* **Penyimpanan Pesan**: ScyllaDB NoSQL (Cassandra-compatible) untuk persistensi jutaan pesan obrolan.
* **Event Broker**: Apache Kafka (KRaft mode) untuk asynchronous message ingestion & processing.
* **Cloud & Autentikasi**: Firebase Authentication & Cloud Firestore terintegrasi dengan offline fallback.
* **Degraded Mode**: Redis/ScyllaDB/Kafka punya fallback in-memory, sehingga server tetap hidup saat infrastruktur belum siap.

<p align="left">
  <a href="https://play.google.com/store/apps/details?id=com.karyalangitdigital.agentra">
    <img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" height="52" alt="Get it on Google Play" />
  </a>
</p>

---

## Arsitektur Sistem

![Diagram Arsitektur Sistem Agentra AI](assets/images/architecture_diagram.jpg)

### Diagram Alur Layanan

```mermaid
flowchart TD
    subgraph Client["Frontend Client (Flutter)"]
        UI["UI Screens & Widgets\n(Chat, Voice, Media, Gallery)"]
        FS["Firebase Service\n(Auth & Cloud Firestore)"]
        SS["Storage & AI Service\n(Local Cache & Sync)"]
    end

    subgraph Backend["Go Backend Server (:8080)"]
        GIN["Gin Engine & CORS"]
        AUTH["Hybrid Auth Middleware"]
        API["REST & SSE Streaming Handlers"]
    end

    subgraph Infra["Container Infrastructure (Docker)"]
        REDIS[("Redis 7 (:6379)\nPrompt Cache & Sessions")]
        KAFKA[("Apache Kafka (:9092)\nEvent Queue KRaft")]
        SCYLLA[("ScyllaDB (:9042)\nNoSQL Database")]
    end

    subgraph AI["AI Model Providers"]
        DEEP["DeepInfra / OpenAI LLM"]
        FLUX["Together AI (Flux / Juggernaut)"]
        SUNO["Kie AI (Suno V6 Music)"]
        LOCAL["Local LM Studio (RTX GPU)"]
    end

    UI --> SS & FS
    SS -->|HTTP / SSE| GIN
    GIN --> AUTH --> API
    API <--> REDIS
    API --> KAFKA
    KAFKA -->|Background Consumer| SCYLLA
    API <--> SCYLLA
    API <--> DEEP & FLUX & SUNO & LOCAL
```

---

## Fitur Utama

1. **Multi-Modal AI Interactions**:
   * **Real-time SSE Streaming Chat**: Menjawab cepat dengan animasi ketikan dan markdown code highlighting.
   * **AI Image Generation**: Pembuatan gambar artistik beresolusi tinggi via Together AI (*Juggernaut-Lightning-Flux*).
   * **AI Music Generation**: Pembuatan lagu dan musik instrumen otomatis via Suno V6 AI.
   * **Voice & Speech**: Integrasi Voice STT (*Speech-to-Text*) dan Edge TTS natural multi-bahasa.
   * **Vision & Scanner**: Pemindai kode batang (*barcode*) dan integrasi kamera.
   * **Web Search Augmentation**: Pencarian informasi eksternal real-time.

2. **Enterprise Dual-Authentication & Sync**:
   * Mendukung registrasi dan login lintas akun via **Firebase Auth**.
   * Otomatis melakukan sinkronisasi data profil dan chat session ke Cloud Firestore serta ScyllaDB lokal.
   * **Offline Resilient**: Bila koneksi server/internet terputus, sesi tetap tersimpan di lokal storage dan otomatis disinkronkan saat online kembali.

3. **Orkestrasi Satu-Klik (One-Click Local Development)**:
   * Menjalankan seluruh ekosistem (Database, Redis, Kafka, Backend, dan Frontend) secara sinkron hanya dengan satu klik.

4. **Ketahanan Operasional (Operational Resilience)**:
   * Login memverifikasi kredensial langsung ke database (bukan cache), sehingga autentikasi tetap benar saat Redis aktif.
   * Sesi & pesan obrolan dibaca dari ScyllaDB saat cluster online, dan dari fallback in-memory saat belum siap — tidak ada lagi data yang hilang setelah restart.
   * Endpoint `/health` (liveness) dan `/ready` (readiness) melaporkan status dependency yang sebenarnya.
   * Backend menangani `SIGTERM` dengan graceful shutdown sehingga stream SSE yang sedang berjalan tidak terputus.

---

## Cara Menjalankan Proyek (Sekali Klik)

### Prasyarat
| Tool | Versi yang dipakai |
|------|--------------------|
| Flutter | 3.50.1 (Dart 3.14.0) |
| Go | 1.22+ (terverifikasi pada 1.27.4) |
| Docker Desktop | 29.x (Redis, ScyllaDB, Kafka, image backend) |
| JDK | 17 (untuk build Android) |
| Android SDK | compileSdk 37, AGP 9.3.1, Kotlin 2.4.21, Gradle 9.5.0 |

Pastikan `flutter doctor` tidak melaporkan isu sebelum menjalankan proyek.

### Opsi 1: Lewat Skrip Otomatis (Direkomendasikan)
Cukup jalankan file batch di direktori root:
```bat
# Jalankan di Command Prompt atau klik ganda:
start_dev.bat
```
Atau via PowerShell:
```powershell
.\start_dev.ps1
```
> **Skrip akan otomatis**:
> 1. Menghidupkan ScyllaDB, Redis 7, dan Kafka di Docker.
> 2. Menjalankan Go Backend Server di port 8080 dan menunggu health-check siap.
> 3. Membuka Frontend Flutter di Google Chrome (http://localhost:3000).

---

### Opsi 2: Lewat VS Code / Antigravity IDE (Compound Launch F5)
1. Buka tab **Run and Debug** (`Ctrl + Shift + D`).
2. Pilih compound configuration:
   * **`Agentra Full Stack (Web + Backend)`** atau
   * **`Agentra Full Stack (Android + Backend)`**
3. Tekan **F5** untuk langsung memulai backend dan frontend dengan live debugger terhubung.

> **Catatan Windows Desktop**: konfigurasi `Frontend: Flutter (Windows Desktop)` sudah dihapus karena
> build desktop memerlukan **Developer Mode** Windows (symlink untuk plugin). Untuk mengaktifkannya:
> `start ms-settings:developers`, lalu `flutter run -d windows`.

---

### Opsi 3: Full Container via Docker Compose
Jika Anda ingin menjalankan seluruh backend dan infrastruktur database di container:
```bash
# Menjalankan Redis, Kafka, ScyllaDB, dan Go Backend:
docker compose up -d

# Memeriksa status kesehatan server:
curl http://localhost:8080/health   # liveness (200 selama proses hidup)
curl http://localhost:8080/ready    # readiness (503 jika Redis/ScyllaDB belum siap)
```

---

## Struktur Direktori Proyek

```
Agentra/
├── .vscode/
│   ├── launch.json              # Konfigurasi compound multi-target debugging (F5)
│   └── tasks.json               # Pre-launch task untuk container database
├── assets/
│   └── images/                  # Aset gambar resmi terdaftar di pubspec.yaml
├── android/                     # Proyek Android (AGP 9.3.1, Kotlin 2.4.21, Gradle 9.5.0)
├── web/                         # Target Flutter Web (flutter run -d chrome)
├── windows/                     # Target Flutter Desktop (butuh Developer Mode Windows)
├── lib/
│   ├── firebase_options.dart    # Konfigurasi resmi Firebase multi-platform
│   ├── main.dart                # Entry point aplikasi & inisialisasi tema
│   ├── models/
│   │   ├── chat_message.dart    # Model pesan obrolan & payload streaming
│   │   ├── chat_session.dart    # Model sesi riwayat obrolan
│   │   └── user_profile.dart    # Model profil pengguna & preferensi AI
│   ├── screens/                 # 23 Layar interaktif UI/UX
│   │   ├── chat_screen.dart     # Layar percakapan utama & AI multi-modal
│   │   ├── home_screen.dart     # Beranda navigasi & quick prompt cards
│   │   ├── onboarding_screen.dart # Layar selamat datang interaktif
│   │   ├── login_screen.dart    # Layar login akun Firebase / lokal
│   │   ├── register_screen.dart # Layar registrasi pengguna
│   │   └── ...                  # Layar pengaturan, suara, galeri, scanner, dll.
│   ├── services/
│   │   ├── ai_service.dart      # Router multi-model AI (LLM, Image, Music)
│   │   ├── auth_service.dart    # Logika autentikasi dual-layer (Firebase + Go)
│   │   ├── firebase_service.dart# Wrapper SDK Firebase Auth & Firestore
│   │   ├── locale_service.dart  # Lokalisasi multi-bahasa (ID & EN)
│   │   ├── storage_service.dart # Multi-tier caching & sinkronisasi ScyllaDB
│   │   └── security_vault.dart  # Proteksi API key via byte-masking
│   ├── theme/
│   │   └── app_theme.dart       # Sistem desain, warna pastel pink & tipografi
│   └── widgets/                 # Komponen UI modular & builder kustom
├── services/
│   └── api/                     # Golang Enterprise Backend Engine
│       ├── cmd/
│       │   ├── api/main.go      # Entry point server Gin, router, health & graceful shutdown
│       │   └── migrate/main.go  # Database migration CLI tool
│       ├── database/
│       │   ├── schema.cql       # Skema tabel ScyllaDB Keyspace 'chatai'
│       │   └── migrations/      # Migrasi CQL berversi untuk cluster yang sudah berjalan
│       ├── internal/
│       │   ├── auth/            # JWT token utils (hash, verify)
│       │   ├── cache/           # Redis 7 client & semantic prompt cache
│       │   ├── config/          # Configuration loading from env
│       │   ├── domain/          # Domain models & repository interfaces
│       │   ├── kafka/           # Producer & background consumer Kafka
│       │   ├── repository/      # ScyllaDB & Redis implementations
│       │   ├── services/        # Business logic: Auth, Chat, Image, Music
│       │   ├── storage/         # S3/MinIO object storage abstraction
│       │   └── transport/
│       │       └── http/        # Gin handlers, router, middleware, rate limiter
│       ├── Dockerfile           # Multi-stage minimal runtime image (non-root + healthcheck)
│       └── .env.example         # Template konfigurasi variabel lingkungan
├── .github/workflows/ci.yml     # CI: analyze, test, go vet/build/test, compose validation
├── test/
│   └── widget_test.dart         # Unit & smoke test terverifikasi
├── docker-compose.yml           # Unified Docker Compose di root
├── start_dev.bat                # Skrip 1-klik launch (Batch)
├── start_dev.ps1                # Skrip 1-klik launch (PowerShell)
└── pubspec.yaml                 # Dependensi Flutter
```

---

## Referensi API Backend

Semua endpoint di bawah prefix `/api/v1`. Endpoint bertanda 🔒 memerlukan header `Authorization: Bearer <token>` (JWT dari `/auth/login`, atau token Firebase/`local_token_*`).

| Method | Path | Auth | Keterangan |
|--------|------|------|------------|
| GET | `/health` | - | Liveness, selalu 200 selama proses hidup |
| GET | `/ready` | - | Readiness, 503 bila Redis/ScyllaDB masih fallback in-memory |
| POST | `/auth/register` | - | Registrasi user |
| POST | `/auth/login` | - | Login, mengembalikan JWT |
| POST | `/auth/send-otp` | - | Kirim kode OTP ke email |
| POST | `/auth/verify-otp` | - | Verifikasi kode OTP |
| GET | `/user/profile` | 🔒 | Ambil profil user |
| PATCH / PUT | `/user/profile` | 🔒 | Perbarui profil user |
| POST | `/chat/stream` | 🔒 | Chat AI via SSE streaming |
| GET | `/chat/sessions` | 🔒 | Daftar sesi obrolan user |
| POST | `/chat/sessions` | 🔒 | Simpan/perbarui sesi obrolan |
| DELETE | `/chat/sessions/:id` | 🔒 | Hapus sesi obrolan |
| POST | `/image/generate` | 🔒 | Generate gambar AI |
| POST | `/music/generate` | 🔒 | Generate musik AI |
| POST | `/chat/public-stream` | - | Varian publik untuk pengujian lokal |
| POST | `/image/public-generate` | - | Varian publik untuk pengujian lokal |
| POST | `/music/public-generate` | - | Varian publik untuk pengujian lokal |

Format `ChatMessage` menerima dua bentuk (`text`/`sender` dari aplikasi Flutter, dan `content`/`role` dari klien HTTP biasa), dan mengembalikan keduanya agar klien lama tetap kompatibel.

---

## Variabel Lingkungan (services/api/.env)

Salin `services/api/.env.example` menjadi `services/api/.env` lalu sesuaikan kredensialnya. File `.env` sudah di-ignore oleh git, jadi aman untuk kredensial lokal.

```env
PORT=8080
GIN_MODE=debug
JWT_SECRET=ganti_dengan_secret_acak_minimal_32_karakter
JWT_EXPIRATION_HOURS=72

# AI Providers
DEEPINFRA_API_KEY=your_deepinfra_key
DEFAULT_AI_MODEL=google/gemma-3-27b-it
AI_API_BASE_URL=https://api.deepinfra.com/v1/openai
TOGETHER_API_KEY=your_together_ai_key
TOGETHER_IMAGE_MODEL=Rundiffusion/Juggernaut-Lightning-Flux
KIE_API_KEY=your_kie_suno_key

# Database & Broker
SCYLLA_HOSTS=127.0.0.1
SCYLLA_KEYSPACE=chatai
KAFKA_BROKERS=127.0.0.1:9092
REDIS_ADDR=127.0.0.1:6379
REDIS_PASSWORD=
```

Saat dijalankan lewat Docker Compose, `SCYLLA_HOSTS`, `KAFKA_BROKERS`, dan `REDIS_ADDR` ditimpa otomatis menjadi nama service (`scylladb`, `kafka`, `redis`).

### Migrasi Database

`schema.cql` hanya dijalankan otomatis pada volume ScyllaDB yang masih baru. Untuk cluster yang sudah berjalan, terapkan migrasi berurutan (kompatibel mundur, nullable column):

```bash
docker exec -i agentra_scylladb cqlsh < services/api/database/migrations/001_chat_session_payload.cql
```

---

## Pengujian dan Kualitas Kode

Proyek ini telah lulus verifikasi pengujian otomatis:

* **Flutter Test**: `flutter test` (All tests passed)
* **Flutter Static Analysis**: `flutter analyze` (No issues found)
* **Flutter Web Build**: `flutter build web --release` (Built build\web)
* **Flutter Android Build**: `flutter build apk --debug` (Built app-debug.apk)
* **Go Backend Vet**: `cd server && go vet ./...` (Clean)
* **Go Backend Tests**: `cd server && go test ./...` (database, middleware, services ok)
* **Docker Compose**: `docker compose config -q` (valid)
* **Docker Image**: `docker build ./server` (build sukses, healthcheck aktif)

CI menjalankan seluruh pemeriksaan di atas secara otomatis pada setiap push dan pull request ke `main` (`.github/workflows/ci.yml`).

---

## Lisensi
Hak Cipta (c) 2026 Karya Langit Digital. Dilindungi Undang-Undang.
