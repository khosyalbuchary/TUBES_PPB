# SiKekar — BKK Cilacap

**SiKekar** (*Sistem Informasi Skrining Penyakit Menular TB & HIV*) adalah aplikasi lintas platform (**Android** dan **Web/Chrome**) berbasis Flutter untuk mendukung alur layanan skrining kesehatan pelaku perjalanan di **Balai Kekarantinaan Kesehatan (BKK) Cilacap**.

> **Status Proyek:** Repositori utama **Tugas Besar Pemrograman Perangkat Bergerak (PPB)** — **Telkom University**. Antarmuka, navigasi multi-peran, dan penyimpanan sesi lokal sudah aktif; layanan backend, generator QR resmi, serta hasil pemeriksaan medis saat ini masih menggunakan **data simulasi** sebelum integrasi API penuh.

---

## Fitur Utama

### Autentikasi & Keamanan Sesi
- Dua peran terpisah dengan *route guard* **GoRouter**: **Peserta** (`/peserta`) dan **Petugas BKK** (`/petugas`).
- Belum login otomatis diarahkan ke `/login` (tetap dapat membuka `/register`); masing-masing peran diblokir dari halaman peran lainnya.
- Penyimpanan sesi lokal (token, profil pengguna, dan preferensi tema) melalui `flutter_secure_storage` dengan *fallback in-memory* agar aman di Chrome maupun pengujian unit.
- Mendukung **Mode Terang & Mode Gelap** yang tersimpan otomatis.
- Tersedia tombol **Isi data uji** pada halaman Login (Peserta & Petugas) dan Register untuk mempercepat pengujian.

### Portal Peserta (`/peserta`)
- **Ringkasan:** Status skrining, pos tujuan, kesiapan berkas, panduan langkah berikutnya sesuai status, serta pintasan ke simulasi skrining mandiri **TB & HIV**.
- **Skrining Mandiri & Privasi (Simulasi):** Deklarasi perjalanan ringkas, *disclaimer* bahwa kuesioner bukan diagnosis medis, layar persetujuan kerahasiaan (*informed consent*) sebelum pertanyaan risiko HIV, serta penjelasan singkat (*"Mengapa ditanyakan?"*) di setiap pertanyaan.
- **Tiket QR:** Kartu tiket digital bergaya *boarding pass* berformat `BKK-P01-XXXX` / `BKK-P02-XXXX` yang berubah mengikuti pos aktif, dilengkapi masa berlaku simulasi, efek balik kartu (3D flip), *Mode Terang QR*, dan ringkasan siap simpan.
- **Pos BKK:** Peta skema vektor interaktif **POS-01 Pelabuhan Tanjung Intan** (jalur laut) dan **POS-02 Bandara Tunggul Wulung** (jalur udara) untuk melihat layanan serta memilih pos tujuan.
- **Panduan:** FAQ ramah pengguna, bantuan pos, info keamanan sesi, serta bagian **Info Demo & Teknis** terpisah untuk pengujian.

### Konsol Petugas BKK (`/petugas`)
- **Ringkasan:** Kartu metrik live (Total Antrean, Menunggu, Terverifikasi, Tindak Lanjut), visualisasi statistik simulasi, dan daftar antrean terbaru.
- **Pindai QR:** Simulasi pemindaian kamera, input manual kode tiket (`BKK-P01-XXXX` / `BKK-P02-XXXX`) dengan contoh kode valid, validasi format, dan aksi pencatatan hasil verifikasi.
- **Antrean:** Pencarian nama/kode tiket, filter status, tampilan *Master-Detail* di layar lebar (*bottom sheet* di mobile), pencatatan catatan petugas, serta pembatalan cepat (*Undo*). Catatan sensitif dipisahkan aksesnya dari daftar umum (`HIV-LOCKED-XX`).
- **Pos & Panduan:** Pengaturan pos tugas aktif, SOP verifikasi singkat, dan detail sesi petugas.

---

## Dokumentasi Tampilan Aplikasi

| Halaman Login | Halaman Register |
| :---: | :---: |
| ![Login](docs/screenshots/login.jpg) | ![Register](docs/screenshots/register.jpg) |

| Portal Peserta (Ringkasan) | Tiket QR Digital |
| :---: | :---: |
| ![Peserta Ringkasan](docs/screenshots/peserta_ringkasan.jpg) | ![Tiket QR](docs/screenshots/peserta_tiket_qr.jpg) |

| Konsol Petugas BKK |
| :---: |
| ![Petugas Dashboard](docs/screenshots/petugas_dashboard.png) |

---

## Cakupan Pos BKK Cilacap (Simulasi)

| Kode Pos | Lokasi | Jalur | Format Kode Tiket |
| :--- | :--- | :--- | :--- |
| `POS-01` | Pelabuhan Tanjung Intan | Jalur Laut | `BKK-P01-XXXX` |
| `POS-02` | Bandara Tunggul Wulung | Jalur Udara | `BKK-P02-XXXX` |

---

## Teknologi & Package

- **Framework:** Flutter (target **Android** & **Web/Chrome**)
- **State Management:** `provider`
- **Routing & Role Guard:** `go_router`
- **Secure Storage:** `flutter_secure_storage` (konstruktor default tanpa parameter *deprecated*)
- **Environment Config:** `flutter_dotenv` (dengan pengaman `try-catch` agar aman di Web & *unit test*)
- **Tipografi:** `google_fonts` (*Playfair Display*, *Plus Jakarta Sans*, *JetBrains Mono*)

Kompatibilitas lintas platform dijaga dengan menghindari impor `dart:io`, memakai `kIsWeb` / `defaultTargetPlatform`, serta membungkus `HapticFeedback` dengan pengecekan `!kIsWeb`.

---

## Struktur Folder (Clean Architecture)

```text
lib/
├── core/
│   ├── routes/
│   │   └── app_router.dart           # Konfigurasi GoRouter, guard peran & transisi
│   ├── security/
│   │   └── token_storage.dart        # Penyimpanan token, sesi, tema + fallback memory
│   └── theme/
│       └── app_theme.dart            # Palet warna & ThemeData (Terang / Gelap)
├── models/
│   ├── pos_bkk_model.dart            # Data POS-01 & POS-02
│   ├── screening_ticket_model.dart   # Model tiket, status, risiko & hasil skrining
│   └── user_model.dart               # UserRole & UserModel
├── providers/
│   ├── auth_provider.dart            # State autentikasi & pemulihan sesi
│   └── theme_provider.dart           # State toggle Mode Terang / Gelap
├── services/
│   ├── auth_service.dart             # Stub simulasi autentikasi (TODO integrasi API)
│   └── screening_service.dart        # Stub simulasi skrining TB/HIV & antrean petugas
├── widgets/
│   ├── portal_ui.dart                # Peta vektor Cilacap, kartu tiket QR, komponen UI
│   └── sikekar_motion.dart           # Komponen transisi, tombol taktil & animasi mikro
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   └── home/
│       ├── peserta_home_screen.dart
│       └── petugas_home_screen.dart
└── main.dart
docs/
└── screenshots/                      # Dokumentasi tampilan aplikasi
test/
└── widget_test.dart
```

---

## Konfigurasi Lingkungan (`.env`)

Buat file `.env` di root proyek (sejajar dengan `pubspec.yaml`) dengan menyalin dari `.env.example`:

```env
API_BASE_URL=http://localhost:8000/api
```

Pastikan `.env` terdaftar di `.gitignore` agar kredensial lokal tidak ikut ter-commit ke GitHub.

---

## Cara Menjalankan Proyek

1. **Clone repositori**
   ```powershell
   git clone [https://github.com/khosyalbuchary/TUBES_PBB.git](https://github.com/khosyalbuchary/TUBES_PBB.git)
   cd TUBES_PBB
   ```

2. **Siapkan dependency & file `.env`**
   ```powershell
   Copy-Item .env.example .env
   flutter pub get
   ```

3. **Jalankan di Web (Chrome)**
   ```powershell
   flutter run -d chrome
   ```
   > Jika koneksi debugger Chrome terasa lambat, gunakan mode rilis untuk mengecek tampilan dan animasi dengan lebih cepat:
   > ```powershell
   > flutter run -d chrome --release
   > ```

4. **Jalankan di Android (perangkat fisik USB / emulator)**
   ```powershell
   flutter run
   ```

5. **Pemeriksaan kode & build web**
   ```powershell
   flutter analyze
   flutter test
   flutter build web --no-tree-shake-icons
   ```

---

## Catatan Data Uji & Privasi

- Gunakan tombol **Isi data uji** di halaman **Login** (tersedia pilihan **Peserta** dan **Petugas BKK**) atau **Register** untuk masuk tanpa backend aktif.
- Seluruh nama peserta/petugas (*Raka Pratama*, *dr. Nadia Kusuma*), nomor identitas, jam layanan pos, kontak bantuan, indikator gejala, dan kode QR dalam repositori ini adalah **data simulasi**.
- Kuesioner skrining awal **bukan diagnosis medis**. Seluruh stub integrasi backend ditandai komentar `// TODO(api): ...` di dalam folder `lib/services/`.

---

## Tim & Pembagian Tugas

Proyek capstone **Pemrograman Perangkat Bergerak — BKK Cilacap**:
- **Khosy Al Buchary** — Arsitektur aplikasi, autentikasi, keamanan sesi, dan skrining mandiri.
- **Azka** — Kode QR, dashboard petugas, dan integrasi API.
- **Rayhan** — UI/UX, riwayat pemeriksaan, dan dokumentasi.

---

## Rencana Pengembangan Selanjutnya

- Menghubungkan `AuthService` dan `ScreeningService` ke endpoint backend asli serta generator QR resmi.
- Melengkapi riwayat pemeriksaan dinamis dan penyesuaian akhir sesuai masukan dosen.
- Menyiapkan build rilis Android (`.aab`) untuk kebutuhan *submission* **Google Play Console**.
