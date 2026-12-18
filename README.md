<div align="center">

# ☕ MOKA — Y2K Pixel Art POS & Cafe E-Commerce

**Aplikasi Kasir (*Point of Sale*) & Cafe E-Commerce lintas platform bergaya Retro Y2K Pixel Art yang dibangun dengan Flutter, PHP/MySQL, Firebase Auth, Midtrans Snap, dan RajaOngkir.**

<br />

![Flutter](https://img.shields.io/badge/Flutter-Android_%26_Web-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![PHP](https://img.shields.io/badge/PHP-REST_API-777BB4?style=for-the-badge&logo=php&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Google_Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Midtrans](https://img.shields.io/badge/Midtrans-Snap_Sandbox-002855?style=for-the-badge)

<br />

[**🌐 Live Demo Web**](https://mokapos.valenorion.my.id) &nbsp;•&nbsp;
[**📦 Download APK (Releases)**](https://github.com/Valenorion/moka-pos-app-demo-flutter/releases) &nbsp;•&nbsp;
[**🐞 Laporkan Bug**](https://github.com/Valenorion/moka-pos-app-demo-flutter/issues)

</div>

---

## 📖 Tentang Project

**MOKA** awalnya dikembangkan sebagai proyek *Ujian Tengah Semester (UTS)* bertema *Retro Y2K Pixel Art*, lalu dikembangkan lebih lanjut menjadi aplikasi **POS & Cafe E-Commerce *full-stack*** yang siap jalan di **Android APK** maupun **Flutter Web**.

Menggabungkan estetika piksel yang hangat dengan alur transaksi produksi, MOKA memisahkan ruang kerja **Kasir Terminal** dan **Panel Admin**, dilengkapi autentikasi multi-provider, perhitungan pajak dan ongkos kirim otomatis, pembayaran digital **Midtrans Snap (Sandbox)**, bukti transaksi digital, serta pelaporan **PDF** dan **Excel**.

---

## 🏗️ Arsitektur Sistem

```text
┌─────────────────────────────────────┐
│     Flutter Client (Web & APK)      │
│   Kasir Terminal  •  Panel Admin    │
└──────────┬──────────────────┬───────┘
           │                  │
           ▼                  ▼
┌─────────────────────┐  ┌─────────────────────────────┐
│    Firebase Auth    │  │   Backend REST API (PHP)    │
│   Google Sign-In    │  │  • Verifikasi Token RS256   │
│  (ID Token RS256)   │  │  • Role Check Kasir/Admin   │
└─────────────────────┘  │  • MySQL Transaction Logic  │
                         └──┬───────────┬───────────┬──┘
                            │           │           │
                            ▼           ▼           ▼
                       ┌─────────┐ ┌─────────┐ ┌──────────┐
                       │  MySQL  │ │Midtrans │ │RajaOngkir│
                       │Database │ │  Snap   │ │ Shipping │
                       └─────────┘ └─────────┘ └──────────┘
```

---

## ✨ Fitur Utama

### 🎨 Antarmuka Retro Y2K Pixel Art & Motion
- Desain kustom bernuansa hangat menggunakan font ***Pixelify Sans*** & ***VT323*** dengan animasi antarmuka dan efek kartu interaktif.
- *Splash screen* beranimasi dengan logo berdenyut, indikator *loading* piksel, dan pengecekan sesi otomatis.
- Logo **Google multi-warna asli** berbasis aset lokal (`assets/images/google_logo.png`) agar bebas kendala CORS dan tetap tajam saat offline.

### 🔐 Autentikasi Multi-Provider & Pemisahan Portal
- **Login Manual** menggunakan `user_id` (*case-sensitive*) atau email (*case-insensitive*), dilengkapi fitur ubah profil dan ganti password dari halaman akun.
- **Masuk dengan Google (Firebase Auth)** untuk Web (`signInWithPopup`) dan Android (`google_sign_in`), diverifikasi ulang di backend PHP menggunakan **Firebase ID Token (RS256)** dan otomatis membuat entri akun baru pada tabel `user` serta `konsumen`.
- **Pemisahan Portal Kasir & Admin** — validasi `hak_akses` diterapkan di backend (`HTTP 403`) maupun frontend sehingga akun Admin tidak dapat masuk melalui portal Kasir dan sebaliknya.

### ☕ Katalog POS Interaktif
- Filter kategori menu (*Signature*, *Coffee*, *Non-coffee*), pratinjau detail produk, kontrol tambah/kurang cepat, dan *Pull-to-Refresh*.
- Data katalog dan gambar produk terhubung langsung dengan backend PHP/MySQL.

### 💳 Terminal Checkout, Ongkir & Pembayaran Multi-Metode
- Kalkulasi subtotal, **pajak PB1 (10%)**, dan estimasi **ongkos kirim RajaOngkir** secara otomatis.
- **Midtrans Snap (Sandbox)** — pembuatan sesi pembayaran otomatis dengan *finish redirect URL* kustom (`payment_finish.html`), pengecekan status/webhook, serta kartu bukti transaksi digital (**`MidtransReceiptCard`**) berisi *Order ID*, *Transaction ID* (+ tombol salin), kanal/VA, nominal, dan waktu lunas.
- Tetap mendukung **transfer manual** (dengan tampilan gambar bukti bayar) serta tampilan/pencetakan **struk termal digital**.

### 📊 Riwayat Transaksi & Panel Admin
- Log riwayat pesanan terintegrasi database MySQL lengkap dengan opsi membuka ulang struk digital atau bukti pembayaran.
- **Panel Admin responsif (Desktop & Mobile)** untuk mengelola produk/menu (tambah, edit, upload gambar, hapus), memantau/menghapus transaksi, dan mengelola menu profil admin.
- **Export Laporan** transaksi ke format **PDF** dan **Excel**.

### 🧪 Pengujian Otomatis
- Dilengkapi **15 file unit & widget test** di direktori `test/` yang mencakup layanan autentikasi, model transaksi, integrasi Midtrans, UI checkout, `MidtransReceiptCard`, tata letak mobile admin, dan export laporan.

---

## 🎨 Palet Warna & Tipografi

| Elemen | Nilai | Penggunaan |
| :--- | :--- | :--- |
| **Espresso Brown** | `#48291F` | Teks utama, border retro, dan tombol aksi sekunder |
| **Pastel Pink** | `#F4A5B8` | Aksen utama, tombol CTA kasir, dan highlight UI |
| **Display & Body** | `Pixelify Sans` | Judul halaman, badge, dan navigasi |
| **Terminal / Angka** | `VT323` | Tampilan nominal, kode transaksi, dan nuansa struk |

---

## 🛠️ Tech Stack

| Lapisan | Teknologi |
| :--- | :--- |
| **Frontend** | Flutter, Dart (Android APK & Flutter Web) |
| **Backend** | PHP (REST API), verifikasi JWT/RS256 Firebase |
| **Database** | MySQL |
| **Authentication** | Firebase Authentication (`firebase_core`, `firebase_auth`, `google_sign_in`) |
| **Payment Gateway** | Midtrans Snap API *(mode Sandbox)* |
| **Shipping API** | RajaOngkir |
| **Testing** | `flutter_test` (15 file unit & widget test) |
| **Deployment** | cPanel Hosting (HTTPS / AutoSSL) & GitHub Releases |

---

## 📂 Struktur Direktori Project

```text
.
├── android/
│   └── app/
│       └── google-services.json      # Konfigurasi Firebase klien Android
├── assets/
│   └── images/
│       └── google_logo.png           # Aset lokal logo Google asli
├── firebase.json                     # Konfigurasi FlutterFire CLI
├── lib/
│   ├── main.dart                     # Entry point, inisialisasi Firebase & routing
│   ├── firebase_options.dart         # Opsi konfigurasi Firebase multi-platform
│   ├── admin/
│   │   ├── admin_login_page.dart     # Halaman login khusus Portal Admin
│   │   └── ...                       # Halaman manajemen produk, transaksi & laporan
│   ├── config/
│   │   └── api_config.dart           # Konfigurasi base URL REST API backend
│   ├── data/                         # Sumber data & konstanta katalog
│   ├── models/                       # Model data transaksi, admin & produk
│   ├── pages/
│   │   ├── auth_page.dart            # Login/Registrasi Kasir & Google Sign-In
│   │   ├── akun_page.dart            # Profil pengguna & ubah password
│   │   └── ...                       # Splash, dashboard, menu, checkout & riwayat
│   ├── services/
│   │   ├── auth_service.dart         # Integrasi login, register, Google & profil
│   │   └── ...                       # Service transaksi, Midtrans, ongkir & admin
│   ├── theme/                        # Palet warna, tipografi & animasi/motion MOKA
│   └── widgets/                      # Komponen reusable (termasuk MidtransReceiptCard)
└── test/                             # 15 file unit & widget test
```

<details>
<summary><b>📋 Lihat daftar lengkap 15 file pengujian di <code>test/</code></b></summary>

- `admin_mobile_layout_test.dart`
- `admin_models_test.dart`
- `admin_profile_menu_test.dart`
- `admin_service_delete_test.dart`
- `admin_service_report_test.dart`
- `admin_service_upload_test.dart`
- `admin_transaksi_delete_test.dart`
- `auth_service_test.dart`
- `checkout_midtrans_ui_test.dart`
- `menu_data_test.dart`
- `midtrans_receipt_card_test.dart`
- `moka_motion_test.dart`
- `pesanan_page_test.dart`
- `transaksi_model_test.dart`
- `transaksi_service_midtrans_test.dart`

</details>

---

## 🚀 Menjalankan Proyek Secara Lokal

1. **Clone repositori**
   ```bash
   git clone [https://github.com/Valenorion/moka-pos-app-demo-flutter.git](https://github.com/Valenorion/moka-pos-app-demo-flutter.git)
   cd moka-pos-app-demo-flutter
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi backend & Firebase**
   - Sesuaikan *base URL* API backend PHP Anda pada `lib/config/api_config.dart`.
   - Jika memakai proyek Firebase sendiri, jalankan `flutterfire configure` dan daftarkan domain web serta SHA-1 Android di Firebase Console.

4. **Jalankan pengujian & aplikasi**
   ```bash
   # Menjalankan test suite
   flutter test

   # Menjalankan mode debug
   flutter run

   # Build produksi
   flutter build web --release
   flutter build apk --release
   ```

---

## 🗺️ Roadmap Update Berikutnya

- [ ] **Android Deep Link Auto-Return:** mengarahkan pengguna otomatis kembali dari halaman `payment_finish.html` ke aplikasi MOKA setelah pembayaran Midtrans selesai.
- [ ] **Konsistensi Unduh Laporan PDF:** menambahkan opsi unduh langsung (`Content-Disposition: attachment`) bila diperlukan agar perilaku unduhan seragam dengan file Excel (saat ini PDF membuka pratinjau browser terlebih dahulu sebelum diunduh).
- [ ] **Dokumentasi Visual:** menambahkan tangkapan layar UI Kasir Terminal, `MidtransReceiptCard`, Google Sign-In, dan Panel Admin.

---

## ⚠️ Catatan

- Seluruh pembayaran **Midtrans** pada demo ini berjalan dalam mode **Sandbox (simulasi)** — tidak ada transaksi uang asli yang diproses.
- Kredensial server backend PHP, password database, *Server Key* Midtrans, *API Key* RajaOngkir, file `.env`, serta keystore penandatanganan rilis (`.jks` / `key.properties`) **tidak disertakan** dalam repositori publik ini.

---

<div align="center">

Dibuat dengan ☕ dan estetika piksel oleh [**Valenorion**](https://github.com/Valenorion)

</div>
