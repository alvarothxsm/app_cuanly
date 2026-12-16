# Cuanly — Gambaran Proyek

Dokumen ini merangkum isi proyek Cuanly: fungsi aplikasi, struktur kode, alur layar, integrasi Supabase, state management/tema, cara menjalankan, serta hal-hal yang masih belum lengkap. Ditulis berdasarkan pembacaan `lib/`, `pubspec.yaml`, `supabase_schema.sql`, konfigurasi Android, dan test.

---

## 1. Apa itu Cuanly?

Cuanly adalah aplikasi Flutter untuk pemilik usaha kecil (contohnya toko fashion/streetwear) untuk mencatat penjualan, stok produk, status DP (uang muka), dan laba. Aplikasi menampilkan dashboard laba bulanan/mingguan, daftar produk dengan filter status, laporan keuangan per bulan (penjualan, HPP, biaya, laba), serta profil akun/toko.

Data disimpan di Supabase (PostgreSQL + Auth) dengan Row Level Security per pengguna. Jika Supabase tidak dikonfigurasi, aplikasi berjalan dalam **mode demo** memakai data statis (`demoProducts`, `demoDashboard`, `demoReport`).

---

## 2. Struktur Folder `lib/`

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── app_colors.dart
│   ├── app_colors.dart.bak
│   ├── app_prefs.dart
│   ├── app_theme.dart
│   ├── session_cache.dart
│   └── supabase_client.dart
├── screens/
│   ├── splash/splash_screen.dart
│   ├── splash/splash_screen.dart.bak
│   ├── onboarding/onboarding_screen.dart
│   ├── onboarding/onboarding_screen.dart.bak
│   ├── auth/login_screen.dart
│   ├── auth/register_screen.dart
│   ├── beranda/beranda_screen.dart
│   ├── beranda/widgets/dashboard_cards.dart
│   ├── beranda/widgets/dashboard_hero_card.dart
│   ├── beranda/widgets/weekly_chart_card.dart
│   ├── laporan/laporan_screen.dart
│   ├── laporan/widgets/report_hero_card.dart
│   ├── laporan/widgets/report_tabs.dart
│   ├── laporan/widgets/transaction_list.dart
│   ├── produk/produk_list_screen.dart
│   ├── produk/widgets/product_card.dart
│   └── profil/profil_screen.dart
├── services/
│   ├── auth_service.dart
│   ├── product_service.dart
│   └── report_service.dart
└── widgets/
    ├── app_button.dart
    ├── cuanly_logo.dart
    ├── floating_bottom_nav.dart
    ├── load_error_card.dart
    ├── soft_circle.dart
    └── ui_helpers.dart
```

### Penjelasan per file

| File | Fungsi |
| --- | --- |
| `lib/main.dart` | Titik masuk aplikasi; inisialisasi binding, reset onboarding opsional (`RESET_ONBOARDING`), inisialisasi Supabase bila terkonfigurasi, lalu `runApp(CuanlyApp())`. |
| `lib/app.dart` | Mendefinisikan `CuanlyApp` (MaterialApp, tema, home `SplashScreen`) dan `MainShellScreen` (shell 4 tab dengan `IndexedStack` + `FloatingBottomNav` + badge jumlah DP). |
| `lib/core/app_colors.dart` | Palet warna brand: navy, ocean blue (`primary`), teal/cyan, tint permukaan, warna teks, border, dan warna semantik (success/danger/warning). |
| `lib/core/app_colors.dart.bak` | File backup palet lama (tidak di-import); kandidat dibersihkan. |
| `lib/core/app_prefs.dart` | Flag onboarding di `SharedPreferences` memakai versi (`onboardingVersion = 2`), plus reset onboarding dan pembersihan flag legacy. |
| `lib/core/app_theme.dart` | `ThemeData` terang (Material 3): color scheme, app bar, card, tombol, input, divider, snackbar, dan efek splash transparan. |
| `lib/core/session_cache.dart` | Satu pintu untuk membersihkan cache data per-akun di memori saat logout/login (`ProductService.clearCache`, `ReportService.clearCache`). |
| `lib/core/supabase_client.dart` | Konstanta compile-time `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` (default tertanam), flag `isSupabaseConfigured`, dan getter `supabase`. |
| `lib/screens/splash/splash_screen.dart` | Splash animasi logo (shard warna menyatu, brand, tagline), tampil minimal 4 detik, lalu routing ke Beranda/Login/Onboarding. |
| `lib/screens/splash/splash_screen.dart.bak` | Backup versi desain splash sebelumnya; tidak dipakai. |
| `lib/screens/onboarding/onboarding_screen.dart` | Onboarding 3 halaman (catat keuangan, stok otomatis, laba bulanan) dengan indikator, tombol Lanjut/Mulai/Lewati, lalu menyimpan flag dan membuka Login. |
| `lib/screens/onboarding/onboarding_screen.dart.bak` | Backup versi onboarding sebelumnya; tidak dipakai. |
| `lib/screens/auth/login_screen.dart` | Layar login: logo, judul, form email/password (hint only), lupa password (Supabase reset email), tombol Masuk bergradien, tautan Daftar, animasi fade/slide. |
| `lib/screens/auth/register_screen.dart` | Layar daftar akun: nama toko, email, password, konfirmasi; banner mode demo; dialog konfirmasi email; lanjut ke Beranda bila sesi langsung aktif. |
| `lib/screens/beranda/beranda_screen.dart` | Beranda (dashboard): header toko, kartu laba, metrik produk/terjual/DP, grafik laba 7 hari, daftar "Perlu perhatian"; pull-to-refresh. |
| `lib/screens/beranda/widgets/dashboard_cards.dart` | Baris metrik ringkasan dan daftar kartu "Perlu perhatian". |
| `lib/screens/beranda/widgets/dashboard_hero_card.dart` | Kartu gradien gelap berisi total laba bulan ini, progress target, dan tombol "Lihat detail". |
| `lib/screens/beranda/widgets/weekly_chart_card.dart` | Kartu grafik batang laba 7 hari terakhir (Sen–Min) dan total laba mingguan. |
| `lib/screens/laporan/laporan_screen.dart` | Layar Laporan: pilihan bulan, tab Bulan/Pembeli/DP/Rekap, kartu laba, rincian keuangan; data ringkasan dari `ReportService`. |
| `lib/screens/laporan/widgets/report_hero_card.dart` | Kartu gradien ringkasan laba bersih per bulan beserta mini box Penjualan/HPP/Biaya. |
| `lib/screens/laporan/widgets/report_tabs.dart` | `FinancialBreakdown`, `DpTab` (sisa tagihan/DP diterima), dan `RekapTab` (rekap + daftar barang + tombol unduh placeholder). |
| `lib/screens/laporan/widgets/transaction_list.dart` | Tab "Pembeli": statistik mini dan riwayat transaksi **hardcoded** beserta widget baris transaksi. |
| `lib/screens/produk/produk_list_screen.dart` | Layar Produk: pencarian, filter status, tombol tambah produk/catat pengeluaran (belum berfungsi), daftar produk dari `ProductService`, empty/error state. |
| `lib/screens/produk/widgets/product_card.dart` | Kartu baris produk (nama, varian, harga, stok/DP, badge status, tombol "Lunasi" placeholder). |
| `lib/screens/profil/profil_screen.dart` | Layar Profil: kartu identitas toko, info email/status akun, nama toko, dan aksi keluar dengan dialog konfirmasi. |
| `lib/services/auth_service.dart` | Bungkus Supabase Auth: sign in, sign up (metadata `full_name`, `store_name`), sign out + bersihkan cache, status konfigurasi, dan pemetaan error ke pesan Indonesia. |
| `lib/services/product_service.dart` | Model `Product`/`ProductStatus`, mapping dari tabel `products`, cache in-memory, fallback data demo, dan helper format Rupiah. |
| `lib/services/report_service.dart` | Model `DashboardSummary`/`ReportSummary`, query tabel `transactions` (filter `month` dan rentang `created_at`), hitung laba, cache per user, serta data demo. |
| `lib/widgets/app_button.dart` | Tombol seragam (Elevated/Outlined) dengan state loading dan indikator spinner. |
| `lib/widgets/cuanly_logo.dart` | Logo Cuanly (empat kuadran warna + dokumen putih + centang) via `CustomPainter`. |
| `lib/widgets/floating_bottom_nav.dart` | Navigasi bawah melayang berbentuk kapsul kaca (blur), animasi highlight, badge notifikasi, dan konstanta clearance. |
| `lib/widgets/load_error_card.dart` | Kartu error "gagal memuat" dengan tombol "Coba lagi" untuk layar berbasis data. |
| `lib/widgets/soft_circle.dart` | Lingkaran dekoratif transparan untuk latar (dipakai splash & onboarding). |
| `lib/widgets/ui_helpers.dart` | Komponen UI bersama: `SectionHeading`, `AppCard`, `SectionCard`, `InfoRow`, `MiniStatCard`, `EmptyStateCard`. |

---

## 3. Alur Aplikasi

### Splash
1. `SplashScreen` menjalankan animasi masuk dan menunggu **minimal 4 detik**.
2. Secara paralel membaca `AppPrefs.hasCompletedOnboarding()` (timeout 3 detik).
3. Routing:
   - Ada sesi Supabase aktif → `MainShellScreen` (Beranda).
   - Tidak ada sesi, onboarding sudah selesai → `LoginScreen`.
   - Belum onboarding → `OnboardingScreen`.
4. Navigasi memakai `pushAndRemoveUntil` dengan fade, sehingga splash tidak bisa kembali.

### Onboarding
- 3 halaman dengan ilustrasi ikon dan latar biru, indikator halaman.
- Tombol **Lanjut** pindah halaman; di halaman terakhir label berubah **Mulai**.
- Tombol **Lewati** langsung menyelesaikan onboarding.
- Menyimpan `cuanly_onboarding_version` lalu membuka Login.

### Login / Register
- **Login**: email + password (hint saja, tanpa label), "Lupa password?" mengirim email reset lewat Supabase, tombol **Masuk** menandatangani user dan membuka shell utama. Daftar membuka `RegisterScreen`.
- **Register**: nama toko/nama, email, password, konfirmasi. Metadata `full_name` dan `store_name` dikirim saat sign up.
  - Bila email confirmation dimatikan, Supabase mengembalikan sesi → langsung ke Beranda.
  - Bila konfirmasi email aktif, muncul dialog "Cek email kamu" lalu kembali ke Login.

### Beranda (Home)
- Shell utama menampilkan 4 tab dengan `IndexedStack`: **Beranda, Produk, Laporan, Profil**.
- Beranda memuat `ReportService.fetchDashboard()`:
  - Nama toko dari metadata user.
  - Laba bulan ini dan laba mingguan dihitung dari tabel `transactions`.
  - Jumlah produk/terjual/DP dihitung dari tabel `products`.
  - Grafik 7 hari (Senin–Minggu) dari transaksi pada minggu berjalan.
- Tersedia pull-to-refresh dan kartu "Perlu perhatian". Beberapa aksi (notifikasi, lihat detail, buka produk/DP) masih berupa snackbar placeholder.

### Laporan
- Memilih bulan dari daftar **hardcoded** (`Nov 2026`, `Okt 2026`, `Sep 2026`).
- Tab:
  - **Bulan**: kartu laba bersih + rincian penjualan, HPP, laba kotor, biaya, laba bersih.
  - **Pembeli**: statistik dan riwayat transaksi contoh (hardcoded).
  - **DP**: sisa tagihan & DP diterima dari ringkasan; detail transaksi DP masih hardcoded.
  - **Rekap**: rincian keuangan + daftar barang terjual hardcoded + tombol unduh placeholder.
- Ringkasan diambil dari `ReportService.fetchReport(month)` dengan filter kolom `month` (mis. `'Nov 2026'`).

### Produk
- Daftar produk dari tabel `products` (atau data demo).
- Pencarian berdasarkan nama/varian dan filter `Semua/Tersedia/DP/Terjual`.
- Tombol **Tambah produk** dan **Catat pengeluaran** belum memiliki aksi (`onPressed: () {}`).
- Tombol **Lunasi** pada produk DP hanya menampilkan snackbar; belum mengubah data.

### Profil
- Menampilkan nama toko/email dari sesi Supabase (atau "Mode demo").
- Status akun: Mode demo / Belum masuk / Menunggu verifikasi email / Terverifikasi.
- **Keluar**: dialog konfirmasi → `AuthService.signOut()` → cache dibersihkan → kembali ke Login.

---

## 4. Penggunaan Supabase

### Auth (`lib/services/auth_service.dart`)
| Operasi | Pemanggilan Supabase | Catatan |
| --- | --- | --- |
| Masuk | `supabase.auth.signInWithPassword(email, password)` | `SessionCache.clear()` dulu agar tidak mewarisi data akun lama. |
| Daftar | `supabase.auth.signUp(email, password, data: {full_name, store_name})` | Mengembalikan `SignUpResult`; cek apakah sesi langsung aktif atau perlu konfirmasi email. |
| Keluar | `supabase.auth.signOut()` | Cache tetap dibersihkan di `finally`. |
| Reset password | `Supabase.instance.client.auth.resetPasswordForEmail(email)` (dipanggil langsung dari Login) | Link dikirim lewat email Supabase. |
| Status | `currentSession`, `currentUser`, `onAuthStateChange` | Getter tersedia; belum dipakai untuk reaktif logout di shell. |

Pemetaan error Supabase/network ke pesan Indonesia ada di `AuthService.message`.

### Tabel dari `supabase_schema.sql`
1. **`public.products`** — dipakai `ProductService`.
   - Kolom: `id (uuid)`, `user_id`, `name`, `variant`, `price`, `stock`, `status ('available'|'dp'|'sold')`, `dp_paid`, `dp_remaining`, `created_at`, `updated_at`.
   - Trigger `set_updated_at`, index `(user_id, created_at desc)`.
   - RLS aktif: select/insert/update/delete hanya untuk `auth.uid() = user_id`.
2. **`public.transactions`** — dipakai `ReportService`.
   - Kolom: `id`, `user_id`, `month (text, mis. 'Nov 2026')`, `revenue`, `cogs`, `expense`, `dp_received`, `dp_outstanding`, `note`, `created_at`, `updated_at`.
   - RLS dan trigger `updated_at` sama polanya.
   - `month` memakai format tampilan aplikasi agar cocok dengan filter UI.
3. Tabel auth bawaan Supabase: `auth.users` (direferensikan `user_id` dengan `on delete cascade`).

### Service mana memanggil apa
- **`ProductService.fetchProducts()`** → `from('products').select().order('created_at', desc)`; cache statis `_cache`; jika Supabase belum dikonfigurasi mengembalikan `demoProducts`.
- **`ReportService.fetchDashboard()`** → `from('products').select('status')` untuk hitungan status, lalu `from('transactions').select('revenue,cogs,expense,created_at')` dengan filter rentang tanggal untuk laba mingguan/bulanan.
- **`ReportService.fetchReport(month)`** → `from('transactions').select('revenue,cogs,expense,dp_received,dp_outstanding').eq('month', month)`.
- **`AuthService`** → seluruh operasi `supabase.auth`.
- **`SessionCache.clear()`** → `ProductService.clearCache()` + `ReportService.clearCache()`; dipanggil saat login, sign up, dan logout.

Catatan penting: aplikasi **hanya membaca** tabel. Belum ada service/kode untuk insert/update/delete produk maupun transaksi.

---

## 5. State Management, Tema, dan Package

### State management
- Tidak memakai Provider/Riverpod/Bloc/GetX.
- Mengandalkan `StatefulWidget` + `setState`.
- `FutureBuilder` untuk memuat data (`Beranda`, `Laporan`, `Produk`).
- Cache statis in-memory di `ProductService` dan `ReportService` (dibersihkan saat logout/ganti akun lewat `SessionCache`).
- `SharedPreferences` hanya untuk flag onboarding (`AppPrefs`).

### Tema dan warna
- `AppTheme.lightTheme` (Material 3) sebagai tema global di `MaterialApp`.
- Palet utama (`AppColors`):
  - `primary #005792` (ocean blue), `primaryDark #025893`
  - `teal #0099B8` / `cyan` (aksen)
  - `navy #13315C`, `navyDark #0B213D` (teks & gradien)
  - `background #F8FBFC`, `surface #FFFFFF`, `surfaceMuted #F1F7F9`
  - `textPrimary = navy`, `textSecondary #5C7492`
  - success `#0E8F78`, danger `#C0392B`, warning `#B26A00` beserta versi soft.
- Radius umum: tombol/input 14, kartu 16–24, elemen pil 999.
- Splash dan onboarding memakai subset `introBlue/introNavy/introCyan`.

### Package utama (`pubspec.yaml`)
| Package | Versi | Kegunaan |
| --- | --- | --- |
| `flutter` | SDK | Framework UI. |
| `material_ui` | ^1.1.0 (lock 1.11.1) | Dideklarasikan sebagai dependency, namun kode masih mengimpor `package:flutter/material.dart`. |
| `supabase_flutter` | ^2.18.3 | Auth + database Supabase. |
| `shared_preferences` | ^2.5.6 | Menyimpan flag onboarding. |
| `cupertino_icons` | ^1.0.8 | Ikon Cupertino. |
| `flutter_lints` (dev) | ^6.0.0 | Aturan lint. |
| `flutter_test` (dev) | SDK | Unit/widget test. |

Tidak ada package chart, animasi, atau state management tambahan.

### Konfigurasi Android
- Namespace/applicationId: `com.example.cuanly` (masih placeholder).
- Java/Kotlin target 17; AGP `9.3.1`, Kotlin `2.4.20`.
- `compileSdk`, `minSdk`, `targetSdk` mengikuti default Flutter.
- Release masih ditandatangani dengan debug key (ada TODO).
- Label aplikasi `cuanly`, ikon & launch screen masih default template.

---

## 6. Cara Menjalankan dan Build

### Prasyarat
- Flutter SDK yang mendukung Dart `^3.14.0`.
- Akun/proyek Supabase yang sudah menjalankan `supabase_schema.sql` (opsional: tanpa ini aplikasi jalan dengan data demo).

### Instalasi dependency
```bash
flutter pub get
```

### Menjalankan
```bash
# Memakai default yang tertanam di lib/core/supabase_client.dart
flutter run

# Atau eksplisit dengan file define lokal
flutter run --dart-define-from-file=dart_defines.json

# Atau via --dart-define
flutter run \
  --dart-define=SUPABASE_URL=https://PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```

Reset onboarding saat pengujian:
```bash
flutter run --dart-define=RESET_ONBOARDING=true
```

Nama env yang didukung: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (alias lama `SUPABASE_ANON_KEY`).

### Build Android
```bash
flutter build apk --release

# Dengan define eksplisit
flutter build apk --release --dart-define-from-file=dart_defines.json

# Split per ABI
flutter build apk --release --split-per-abi
```
Hasil ada di `build/app/outputs/flutter-apk/`.

### Test & analisis
```bash
flutter test
flutter analyze
```

---

## 7. Known Issues / Yang Masih Incomplete

### Fungsional
- **Tidak ada operasi tulis ke database.** Tidak ada insert/update/delete produk maupun transaksi. Akibatnya laporan akun baru akan selalu nol dan status DP tidak bisa diubah.
- Tombol **Tambah produk** dan **Catat pengeluaran** di layar Produk memakai `onPressed: () {}` (tidak melakukan apa-apa).
- Tombol **Lunasi** pada produk DP hanya menampilkan snackbar.
- Beberapa aksi placeholder lain: notifikasi Beranda, "Lihat detail" ringkasan, "Buka daftar produk"/"Buka laporan DP", dan **Unduh laporan** (snackbar "siap dihubungkan").
- Tab **Pembeli**, sebagian **DP**, dan daftar barang di **Rekap** masih data hardcoded, bukan dari Supabase.
- `targetPercent` selalu `0` untuk data nyata, dan teks "Naik 12% dari bulan lalu" / "vs bulan lalu" hardcoded. Progress target tidak dihitung.
- Pemilihan bulan Laporan hardcoded (`Nov 2026`, `Okt 2026`, `Sep 2026`); belum dinamis dari data.

### Data & konsistensi
- **Dua sumber waktu berbeda**: dashboard menghitung laba dari `transactions.created_at`, sedangkan laporan menyaring dari kolom teks `transactions.month`. Data bisa tidak cocok antar layar.
- Cache hanya membersihkan diri saat login/signup/logout lewat service; perubahan data di luar aplikasi tidak otomatis terlihat sampai `forceRefresh`/pull-to-refresh.
- Badge jumlah DP di `MainShellScreen` dimuat sekali di `initState` dan tidak diperbarui setelah perubahan status produk.
- `MainShellScreen` tidak mendengarkan `onAuthStateChange`; sesi kedaluwarsa tidak otomatis mengembalikan user ke Login.

### Konfigurasi & keamanan
- **`android/app/src/main/AndroidManifest.xml` tidak memiliki izin `INTERNET`.** Izin hanya ada di manifest debug dan profile. Build release berpotensi tidak bisa mengakses Supabase/network sampai `INTERNET` ditambahkan ke manifest main.
- `applicationId` masih `com.example.cuanly`, label `cuanly`, ikon/launch screen default, dan release ditandatangani debug key — belum siap rilis Play Store.
- **URL dan publishable key Supabase tertanam sebagai default** di `lib/core/supabase_client.dart`. `dart_defines.json` berisi kredensial yang sama dan ikut ter-commit, meskipun komentar menyebutnya "gitignored".
- Tidak ada konfigurasi deep link/redirect URL eksplisit untuk reset password maupun konfirmasi email.

### Kode & kualitas
- File backup tertinggal: `lib/core/app_colors.dart.bak`, `lib/screens/onboarding/onboarding_screen.dart.bak`, `lib/screens/splash/splash_screen.dart.bak`.
- Di `produk_list_screen.dart` masih ada kelas privat `_ProductCard` yang tidak dipakai (duplikat dari `widgets/product_card.dart`) — dead code.
- `material_ui` sudah ditambahkan di `pubspec.yaml`, tetapi seluruh kode masih mengimpor `package:flutter/material.dart`; analyzer memunculkan info deprecation yang menyarankan pindah ke `package:material_ui/material_ui.dart`.
- Radius input di `register_screen.dart` (16) berbeda dari tema/`login_screen.dart` (14) — inkonsistensi visual kecil.
- Test lama masih mengharapkan teks lama **"Selamat datang kembali"** di `test/widget_test.dart`, padahal judul Login sekarang **"Selamat datang"**, sehingga test tersebut kemungkinan gagal dan perlu diperbarui.
- `README.md` masih template Flutter default (tidak menjelaskan setup proyek).
- Tidak ada dokumentasi skema/env selain komentar di kode dan `CUANLY_OVERVIEW.md` ini.
