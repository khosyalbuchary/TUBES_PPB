# SiKekar — BKK Cilacap

**SiKekar** (*Sistem Informasi Skrining Penyakit Menular TB & HIV*) adalah aplikasi lintas platform (**Android** dan **Web/Chrome**) berbasis Flutter untuk mendukung alur layanan skrining kesehatan pelaku perjalanan di **Balai Kekarantinaan Kesehatan (BKK) Cilacap**.

> **Status Proyek:** Repositori utama **Tugas Besar Pemrograman Perangkat Bergerak (PPB)** — **Telkom University**. Antarmuka, navigasi multi-peran, penyimpanan sesi lokal, build rilis Android (`app-release.aab`, 79.6 MB), serta proses pendaftaran akun developer **Google Play Console** (`SiKekar Dev`) telah diselesaikan sesuai ketentuan Tubes. Layanan backend, generator QR resmi, serta hasil pemeriksaan medis saat ini masih menggunakan **data simulasi** sebelum integrasi API penuh.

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
| ![Login](docs/screenshots/login.png) | ![Register](docs/screenshots/register.png) |

| Portal Peserta (Ringkasan) | Tiket QR Digital |
| :---: | :---: |
| ![Peserta Ringkasan](docs/screenshots/peserta_ringkasan.png) | ![Tiket QR](docs/screenshots/peserta_tiket_qr.png) |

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

## Cara Menjalankan Proyek

### Prasyarat
- **Flutter SDK & Dart** (sudah terpasang dan terdaftar di `PATH`; cek dengan `flutter doctor`).
- **Git** untuk meng-clone repositori.
- **Google Chrome** (untuk target **Web**) dan/atau **Android Emulator / perangkat fisik Android** dengan *USB Debugging* aktif (untuk target **Android**).
- Editor seperti **VS Code** atau **Android Studio** *(opsional)*.

> **Catatan:** Untuk autentikasi berbasis **Supabase Cloud**, proyek ini **tidak** memerlukan server Supabase lokal/Docker—cukup koneksi internet dan file `.env` yang valid.

### 1. Clone Repositori
```bash
git clone [https://github.com/khosyalbuchary/TUBES_PPB.git](https://github.com/khosyalbuchary/TUBES_PPB.git)
cd TUBES_PPB
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Konfigurasi File `.env`
Salin template `.env.example` menjadi file baru bernama **`.env`** di folder root proyek (sejajar dengan `pubspec.yaml`):

- **PowerShell (Windows):**
  ```powershell
  Copy-Item .env.example .env
  ```
- **Command Prompt (Windows):**
  ```bat
  copy .env.example .env
  ```
- **macOS / Linux / Git Bash:**
  ```bash
  cp .env.example .env
  ```

Isi file `.env` dengan kredensial proyek (tanpa spasi di sekitar `=` dan tanpa tanda kutip tambahan):
```env
API_BASE_URL=http://localhost:8000/api
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<publishable-atau-anon-key-anda>
```

> **Penting:** Pastikan file `.env` menggunakan encoding **UTF-8**, terdaftar di bawah `flutter:` → `assets:` pada `pubspec.yaml`, dan **tidak di-commit ke GitHub** (sudah diabaikan oleh `.gitignore`). Untuk anggota tim, minta nilai kredensial resmi melalui jalur privat.

### 4. Jalankan Aplikasi

- **Web (Google Chrome):**
  ```bash
  flutter run -d chrome
  ```

- **Android (Emulator / Perangkat Fisik):**
  ```bash
  flutter devices
  flutter run -d <device_id>
  ```
  *(Jika hanya ada satu perangkat aktif, cukup jalankan `flutter run`.)*

Saat aplikasi berbasis Supabase berjalan normal, log terminal biasanya menampilkan baris `***** Supabase init completed *****`.

### 5. Analisis Kode & Pengujian
```bash
flutter analyze
flutter test
```

### 6. (Opsional) Regenerate Ikon / Splash Screen & Build Rilis Android
Jika Anda memperbarui file `assets/icon/app_icon.png` atau konfigurasi warna di `pubspec.yaml`:
```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Untuk membuat build rilis Android (`.aab`):
```bash
flutter build appbundle --release
```
*(Membutuhkan konfigurasi signing/keystore lokal di luar repositori publik.)*

### Troubleshooting Singkat
- **Muncul error `"You must initialize the supabase instance before calling Supabase.instance"`:** biasanya disebabkan file `.env` belum dibuat, nilainya masih kosong/placeholder, nama variabel belum persis `SUPABASE_URL` dan `SUPABASE_ANON_KEY`, atau `- .env` belum terdaftar di `assets:` pada `pubspec.yaml`. Setelah memperbaiki `.env`, hentikan total aplikasi (`q` di terminal) lalu jalankan ulang secara bersih:
  ```bash
  flutter clean
  flutter pub get
  flutter run -d chrome
  ```
- **Jika Chrome tidak dapat memuat file `.env`:** Anda juga dapat meneruskan konfigurasi saat *run* menggunakan `--dart-define` (jika `lib/main.dart` sudah mendukung pembacaan `String.fromEnvironment`).
- **Tampilan logo atau splash screen lama masih muncul di Chrome:** jalankan ulang `dart run flutter_native_splash:create`, lakukan *clean run*, lalu tekan **`Ctrl + Shift + R`** di Chrome (atau buka lewat jendela **Incognito**) untuk membersihkan cache browser.
- **Akun Demo / Petugas:** gunakan tombol **Isi data uji** di halaman Login/Register atau akun yang sudah terdaftar di **Supabase Authentication** proyek tim. Registrasi publik hanya diperuntukkan bagi **Peserta**; akun **Petugas BKK** dikelola secara internal.
