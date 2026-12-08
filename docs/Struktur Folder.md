# Struktur Folder Agentra (Target Enterprise)

## 1. Penilaian Singkat

Struktur saat ini **belum setara enterprise**, tetapi fondasinya cukup baik.

### Yang sudah bagus
- Backend Go sudah memakai pola `cmd/` + `internal/`.
- Handler, service, middleware, cache, database, dan kafka sudah dipisah per paket.
- Ada `.github`, `SECURITY.md`, `CONTRIBUTING.md`, dan `docker-compose.yml`.

### Yang membuatnya belum enterprise
1. App Flutter dan `server/` bercampur di root repo. Tidak ada pemisahan `apps/`, `services/`, dan `infra/`.
2. `analyze.log`, `start_dev.bat`, dan `start_dev.ps1` berserakan di root. Sebaiknya masuk ke `scripts/` dan `.gitignore`.
3. Backend tidak punya lapisan repository. `scylla.go` ada di `database/` dan langsung dipakai service, sehingga sulit dites dan sulit ganti DB.
4. Tidak ada migrasi database, `.env.example`, atau kontrak API (OpenAPI). Ini penyebab masalah "desync client-server".
5. Penyimpanan file belum jelas (lokal, Firestore, atau Scylla), dan auth belum jelas sebagai satu sumber kebenaran.
6. Tidak ada `infra/` (Docker per service, CI/CD, deploy), observability (log terstruktur, health check, metrics), maupun test backend.
7. `models.go` satu file besar dan `SCALING_ROADMAP.md` ada di root. Dokumen sebaiknya masuk `docs/`.

> Catatan: penilaian hanya berdasarkan isi `server/internal`. Isi `lib/` belum terlihat, sehingga struktur frontend adalah struktur target standar.

---

## 2. Struktur Target

```
agentra/
├── apps/
│   └── mobile/                     # Flutter (pindahan dari root)
│       ├── lib/
│       │   ├── main.dart
│       │   ├── app/                # router, theme, DI, bootstrap
│       │   ├── core/               # network (dio), error, storage, utils, constants
│       │   ├── features/
│       │   │   ├── auth/           # data/ domain/ presentation/
│       │   │   ├── chat/
│       │   │   ├── image/
│       │   │   ├── music/
│       │   │   └── profile/
│       │   └── shared/             # widget & model lintas fitur
│       ├── test/
│       └── pubspec.yaml
├── services/
│   └── api/                        # Go backend (pindahan dari server/)
│       ├── cmd/api/main.go
│       ├── internal/
│       │   ├── config/
│       │   ├── transport/http/     # router, handler, middleware, dto
│       │   ├── domain/             # entity + interface repository (tanpa dependensi luar)
│       │   ├── service/            # logika bisnis
│       │   ├── repository/         # scylla/, redis/ (implementasi interface)
│       │   ├── platform/           # kafka, storage (s3), ai client, logger
│       │   └── auth/               # jwt, hashing, session
│       ├── migrations/             # file .cql berversi
│       ├── api/openapi.yaml        # kontrak API (sumber kebenaran)
│       ├── Dockerfile
│       └── go.mod
├── infra/
│   ├── docker/                     # compose dev, compose prod
│   ├── k8s/                        # opsional
│   └── ci/
├── scripts/                        # start_dev.ps1, start_dev.bat, migrate, seed
├── docs/                           # SCALING_ROADMAP.md, arsitektur, ADR
├── .github/workflows/              # mobile-ci.yml, api-ci.yml
├── .env.example
└── README.md, LICENSE, SECURITY.md, CONTRIBUTING.md, CODE_OF_CONDUCT.md
```

---

## 3. Keputusan Arsitektur (agar tidak desync lagi)

| Area | Keputusan |
|------|-----------|
| **Database** | ScyllaDB adalah sumber data utama. Redis hanya untuk cache, sesi, dan rate limit. Firestore tidak dipakai sebagai penyimpan data kedua. |
| **Auth** | JWT access token pendek (15 menit) dan refresh token dengan rotasi, disimpan sebagai hash di DB. Password memakai argon2id atau bcrypt. Identitas user diambil dari middleware dan dimasukkan ke `context`, bukan dari body request. |
| **Storage** | S3-compatible (MinIO untuk dev, S3/R2 untuk prod) dengan presigned URL. Server hanya menyimpan metadata (key, owner, mime, size), tidak menyimpan file di disk lokal. |
| **Kontrak API** | `openapi.yaml` jadi acuan. Model Dart dan DTO Go harus cocok dengannya. |

---

## 4. Prompt untuk Agent (tempel ke chat Qubexa)

```text
Tugas: refactor repo "agentra" menjadi monorepo bergaya enterprise tanpa merusak
fungsionalitas yang ada. Kerjakan BERTAHAP; setiap fase harus lolos verifikasi
sebelum lanjut, dan commit terpisah per fase (git mv agar history terjaga).
Selesaikan dulu perbaikan startup panic (route duplikat) yang sedang berjalan.

ATURAN
- Jangan hapus fitur. Jangan ubah perilaku API kecuali tertulis di fase.
- Setelah tiap fase jalankan: `go vet ./... && go build ./... && go test ./...`
  di services/api, dan `flutter analyze && flutter test` di apps/mobile.
- Jangan commit secret. Semua konfigurasi lewat env + .env.example.
- Laporkan ringkasan perubahan dan hasil verifikasi di akhir tiap fase.

FASE 0 – Kebersihan root
- Pindahkan SCALING_ROADMAP.md -> docs/, start_dev.* -> scripts/.
- Tambah analyze.log, build/, .dart_tool/, *.log, .env ke .gitignore; hapus
  analyze.log dari repo. Buat .env.example lengkap.

FASE 1 – Backend (services/api)
- git mv server -> services/api. Perbaiki path import/go.mod/docker-compose/CI.
- Pecah models.go jadi internal/domain/{user,chat,image,music,session}.go.
- Buat interface repository di domain/, implementasi di repository/scylla dan
  repository/redis. Service hanya bergantung pada interface, bukan driver DB.
- Pindahkan handler+middleware ke internal/transport/http/ (handler tipis:
  parse -> panggil service -> response). Pakai DTO terpisah dari entity.
- Satu router terpusat (hilangkan route duplikat), error response seragam
  {code,message,request_id}, log terstruktur (slog) + request_id middleware.
- Tambah endpoint /healthz dan /readyz (cek Scylla, Redis, Kafka).
- Tambah unit test untuk service (mock repository) dan handler (httptest).

FASE 2 – Database
- Buat folder migrations/ berisi file .cql berversi (keyspace, tabel users,
  sessions/refresh_tokens, chats, messages, images, music, dst). Tambah runner
  migrasi di scripts/ dan panggil dari docker-compose.
- Rancang tabel berdasarkan pola query (partition key per user_id, clustering
  waktu desc). Dokumentasikan di docs/database.md.
- Hapus penyimpanan data ganda (Firestore/local storage) yang menduplikasi
  Scylla; sisakan satu sumber kebenaran.

FASE 3 – Auth
- Implement register/login/refresh/logout/me dengan JWT access (15m) +
  refresh token rotasi (hash disimpan, deteksi reuse), hashing argon2id/bcrypt.
- auth_middleware menaruh user_id di context; semua handler memakai itu
  (perbaiki "session user resolution"). Rate limit khusus endpoint auth (Redis).
- Test: token kedaluwarsa, token salah, refresh reuse, akses lintas user ditolak.

FASE 4 – Storage
- Buat interface ObjectStorage di platform/storage dengan implementasi S3
  (MinIO di docker-compose dev). Endpoint: minta presigned upload URL ->
  client upload langsung -> konfirmasi metadata. Validasi mime/size, key
  berformat users/{user_id}/{type}/{uuid}.
- Ganti penyimpanan file lokal di image_service/music_service dengan ini.

FASE 5 – Kontrak API
- Tulis services/api/api/openapi.yaml untuk semua endpoint yang ada.
- Pastikan DTO Go dan model Dart sesuai spesifikasi (audit desync, termasuk
  field `category` yang tadi dibuang server).

FASE 6 – Frontend (apps/mobile)
- git mv lib/test/android/assets/pubspec.* ke apps/mobile. Perbaiki path CI.
- Susun lib/ menjadi app/, core/, features/<fitur>/{data,domain,presentation},
  shared/. Pindahkan kode bertahap per fitur, jaga agar app tetap build.
- core/network: satu klien HTTP (dio) dengan interceptor auth (attach token,
  auto-refresh, retry sekali), base URL dari env/flavor (dev/staging/prod).
- Token disimpan di flutter_secure_storage. Error handling terpusat.
- Tambah widget/unit test minimal untuk auth dan satu fitur.

FASE 7 – Infra & CI
- Dockerfile multi-stage untuk api; docker-compose (api, scylla, redis,
  kafka, minio) di infra/docker.
- .github/workflows: api-ci (vet/build/test/lint) dan mobile-ci
  (analyze/test), keduanya dengan path filter.
- Perbarui README: arsitektur, cara menjalankan dev, struktur folder.

SELESAI JIKA: semua build/test hijau, `docker compose up` menjalankan stack
penuh, alur register -> login -> chat -> upload gambar berjalan end-to-end.
```

---

## 5. Saran Eksekusi

- Pastikan semua perubahan sudah di-commit sebelum agent mulai, dan jalankan di branch baru (misalnya `refactor/monorepo`). Perpindahan folder besar sulit dibatalkan tanpa itu.
- Model `deepseek-v4-flash` cepat tetapi cenderung terburu-buru pada refactor besar. Minta agent mengerjakan **satu fase per pesan**, bukan semuanya sekaligus.
