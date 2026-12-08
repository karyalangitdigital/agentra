# Panduan Kontribusi (Contributing Guide)

Terima kasih atas minat Anda untuk berkontribusi pada pengembangan ekosistem Agentra. Untuk menjaga konsistensi dan standar kualitas kode enterprise, harap ikuti pedoman di bawah ini.

---

## Standar Branching

* `main` : Cabang produksi stabil. Semua kode yang masuk harus melewati review dan validasi pipeline CI.
* `feature/<nama-fitur>` : Pengembangan modul atau fitur baru.
* `bugfix/<nama-bug>` : Perbaikan bug atau resolusi isu.
* `refactor/<cakupan>` : Pembersihan struktur kode tanpa perubahan perilaku eksternal.

---

## Konvensi Commit (Conventional Commits)

Format pesan commit mengikuti standar industri:
`<tipe>(<lingkup>): <deskripsi>`

Contoh tipe:
* `feat`: Fitur baru untuk pengguna
* `fix`: Perbaikan bug
* `docs`: Pembaruan dokumentasi
* `style`: Pemformatan kode (tanpa perubahan logika)
* `refactor`: Restrukturisasi kode
* `test`: Penambahan atau perbaikan pengujian
* `chore`: Pemeliharaan dependensi atau konfigurasi build

---

## Alur Kerja Pengembangan

1. **Sinkronisasi Kode**: Pastikan branch lokal Anda selalu mutakhir dengan cabang `main`.
2. **Pengujian Lokal Mandiri**:
   * Jalankan `flutter analyze` dan `flutter test` sebelum membuat commit.
   * Jalankan `go vet ./...` di dalam subdirektori `services/api/`.
3. **Pull Request**:
   * Buat Pull Request ke cabang `main` dengan deskripsi jelas tentang perubahan yang diajukan.
   * Pastikan semua pipeline otomatis CI menunjukkan status hijau (lulus).
