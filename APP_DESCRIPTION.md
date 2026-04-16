<div align="center">
  <img src="assets/icons/pastii-logo.png" alt="PASTII Logo" width="120" />
  <h1>PASTII</h1>
  <p><b>Platform Absensi HIMA-TI UNIKU</b></p>
  <p><i>Solusi presensi cerdas, akurat, dan bebas "titip absen".</i></p>
</div>

---

## 📖 Deskripsi Utama

**PASTII (Platform Absensi HIMA-TI)** adalah aplikasi kehadiran (absensi) modern berbasis *mobile* yang dikembangkan khusus untuk organisasi HIMA-TI (Himpunan Mahasiswa Teknik Informatika) UNIKU. Aplikasi ini dirancang untuk mengatasi masalah keandalan presensi konvensional (kertas) dan secara efektif mencegah praktik kecurangan seperti "titip absen".

Dengan memanfaatkan integrasi lokasi GPS yang akurat, pengaman biometrik, dan *real-time cloud database*, PASTII memastikan setiap anggota berada di lokasi *event* yang sah pada saat melakukan *check-in* maupun *check-out*.

## ✨ Fitur Unggulan

1. **📍 Validasi Lokasi (Geofencing GPS)**
   Memastikan kehadiran anggota hanya sah jika berada di dalam radius lokasi acara yang ditentukan.
2. **🗺️ Integrasi Peta Cerdas (Live Tracking & Readonly)**
   Visualisasi peta lokasi acara dengan dukungan *Live Tracking* saat presensi, dan *Readonly* peta statis pada halaman detail aktivitas untuk mencegah *overhead* performa.
3. **🔔 Notifikasi Push Real-Time**
   Menerima pengingat acara dan *update* penting secara instan via *Firebase Cloud Messaging* (FCM), ditenagai oleh Supabase Edge Functions yang responsif.
4. **🛡️ Biometric Guard & Google Auth**
   Keamanan tingkat tinggi dengan dukungan *Google Sign-In* dan verifikasi Biometrik (Sidik Jari / *Face ID*) sebelum mengakses data presensi sensitif.
5. **🗂️ Manajemen Event & Divisi**
   Admin dapat dengan mudah menjadwalkan kalender kegiatan (*event*), mengelola koordinat lokasi pendaftar, hingga mengatur penugasan anggota di masing-masing divisi HIMA-TI.
6. **📊 Riwayat Aktivitas & Export**
   Akses riwayat kehadiran yang transparan, lengkap dengan waktu masuk/keluar, dan fitur potret (*screenshot*) bukti absensi.

## 🛠️ Tech Stack

### Frontend (Mobile)
- **Framework:** Flutter (`sdk: flutter`) - Cross-platform mobile development.
- **State Management:** Riverpod (`flutter_riverpod`) - Arsitektur aplikasi deterministik dan reaktif.
- **Maps & Geolocation:** `flutter_map`, `geolocator`, `latlong2`.
- **UI/UX & Utilities:** Google Fonts, Cupertino Icons, Shimmer, Table Calendar.

### Backend (Cloud)
- **Database & Auth:** Supabase (PostgreSQL, PostgREST, Supabase Auth).
- **Edge Functions:** Deno runtime untuk eksekusi serverless logic (misalnya: Notifikasi).
- **Push Notification:** Firebase Cloud Messaging (FCM).

## 🚀 Panduan Menjalankan Proyek (Local Development)

Ikuti langkah-langkah di bawah ini untuk menjalankan PASTII di mesin lokal Anda:

### 1. Persiapan Environment
Pastikan Anda sudah menginstal **Flutter SDK** (minimal `^3.10.4`) dan **Supabase CLI** (jika perlu memodifikasi Edge Functions). 
Buat file konfigurasi `.env` di *root* folder. Anda dapat menjadikan `.env.example` sebagai referensi:
```bash
cp .env.example .env
```
Isi URL dan API key dari proyek Supabase Anda.

### 2. Instalasi Dependensi
```bash
flutter clean
flutter pub get
```

### 3. Build & Run Aplikasi
Untuk menjalankan aplikasi di *emulator* atau perangkat fisik:
```bash
flutter run
```

### 4. Deploy Backend & Edge Functions (Opsional)
Jika ada memperbarui database schema atau Deno Edge Functions (misal `send-event-notification`):
```bash
supabase start
supabase functions serve
# atau deploy
supabase functions deploy send-event-notification
```

---
*Dibuat dengan ❤️ oleh Tim Development HIMA-TI UNIKU.*
