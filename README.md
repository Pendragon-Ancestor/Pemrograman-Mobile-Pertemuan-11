# Rak. — Katalog Produk (Firebase + Cloud Firestore)

Aplikasi Flutter Web untuk tugas Pemrograman Mobile Pertemuan 11 & 12: katalog produk
dengan Cloud Firestore (tulis + baca waktu nyata), Firebase Authentication email/kata
sandi, pembedaan peran admin vs pelanggan lewat security rules, dan penyajian lewat
Firebase Hosting (emulator lokal).

Seluruh backend berjalan di **Firebase Emulator Suite**, jadi praktikum tidak butuh
project Firebase berbayar maupun kuota layanan.

## Laporan

- `../Hasil Laporan/Laporan_P11_Cloud_Firestore.docx` — 16 halaman: konfigurasi emulator, rancangan tiga
  collection, formulir bervalidasi, bukti penulisan data, uji security rules, checklist rubrik.
- `../Hasil Laporan/Laporan_P12_Autentikasi_Hosting.docx` — 17 halaman: pembacaan waktu nyata,
  autentikasi email, pembedaan peran, security rules, hosting emulator, checklist rubrik.

Sampul sudah terisi nama, NIM, kelas, dan dosen pengampu.

## Akses dari HP (satu Wi-Fi dengan laptop)

Emulator mengikat `0.0.0.0`, dan alamat Firestore/Auth di aplikasi mengikuti alamat halaman
dibuka (`Uri.base.host`), jadi cukup buka dari HP dengan IP laptop. IP bisa berubah tiap
reconnect Wi-Fi — cek `ipconfig` sebelum demo:

```
http://<IP-LAPTOP>:5000         # cek IPv4 dengan: ipconfig
```

Syarat: HP dan laptop di jaringan yang sama, dan jaringan tidak mengaktifkan *client isolation*
( Wi-Fi kampus/hotel sering memisahkan klien sehingga HP tidak bisa menghubungi laptop).

Data emulator hilang setiap emulator dimatikan. Supaya bertahan:

```bash
firebase emulators:start --project demo-rak --only auth,firestore,hosting \
  --import ./firestore-data --export-on-exit
```

Untuk akses dari luar jaringan (data seluler, dosen di kampus lain) emulator tidak cukup:
perlu project Firebase sungguhan + `firebase deploy --only hosting`.

## Kebutuhan

- Flutter 3.50+ (Dart 3.14)
- Node.js + `firebase-tools` (`npm install -g firebase-tools`)
- Java JDK (dipakai Firestore/Auth emulator) — bisa memakai JDK bawaan Android Studio
- Python 3 (hanya untuk skrip pengisian data contoh)

## Menjalankan

```bash
# 1. build web
flutter pub get
flutter build web --release

# 2. jalankan emulator (Auth 9099, Firestore 8080, Hosting 5000, UI 4000)
firebase emulators:start --project demo-rak --only auth,firestore,hosting

# 3. isi akun + produk contoh (terminal lain)
python seed_emulator.py

# 4. buka aplikasi
#    http://localhost:5000     aplikasi
#    http://localhost:4000     Emulator UI (lihat dokumen Firestore)
```

Akun demo:

| Email | Kata sandi | Peran |
|---|---|---|
| admin@rak.id | admin123 | admin (halaman *Kelola produk*) |
| rani@contoh.id | rani123 | pelanggan (Katalog, Pesanan, Akun) |

Mendaftar lewat tombol **Buat akun baru** selalu menghasilkan peran `pelanggan`;
peran `admin` hanya diatur dari sisi basis data.

## Struktur

```
lib/
  main.dart                        inisialisasi Firebase + pengarahan ke emulator
  theme.dart                       palet & tema (navy #003366, oranye #F5A623)
  models/product.dart              model Product & OrderItem, format rupiah
  services/auth_service.dart       daftar/masuk/keluar + terjemahan error auth
  services/catalog_repository.dart produk, pesanan, profil (lapisan data terpisah)
  pages/auth_pages.dart            halaman masuk & daftar
  pages/customer_shell.dart        tab Katalog / Pesanan / Akun + pemilihan halaman per peran
  pages/admin_page.dart            kelola produk (CRUD) + formulir produk
  widgets/ui.dart                  header, field berlabel, tombol, baris produk, empty state
firestore.rules                    aturan akses berbasis uid dan peran
firebase.json                      konfigurasi emulator + hosting (public: build/web)
seed_emulator.py                   pengisian data contoh lewat REST emulator
docs/                              tangkapan layar hasil pengujian
```

## Rancangan data

| Collection | Field | Keterangan |
|---|---|---|
| `products` | `name`, `category`, `price`, `image`, `updatedAt` | katalog; dibaca publik, ditulis admin |
| `users` | `name`, `email`, `role`, `createdAt` | profil + peran (`admin`/`pelanggan`) |
| `orders` | `userId`, `userEmail`, `productId`, `productName`, `price`, `qty`, `total`, `status`, `createdAt` | pesanan pelanggan |

## Aturan keamanan (ringkas)

- `products`: `read` untuk semua, `create/update/delete` hanya bila
  `users/{uid}.role == 'admin'`.
- `users`: pengguna hanya boleh membuat profilnya sendiri dengan peran `pelanggan`;
  perubahan peran hanya oleh admin.
- `orders`: `read` hanya untuk pemilik (`resource.data.userId == request.auth.uid`)
  atau admin; `create` hanya atas nama sendiri.

Hasil uji aturan pada emulator:

| Aksi | Tanpa token | Token pelanggan | Token admin |
|---|---|---|---|
| PATCH `products/produk-01` | 403 | 403 | 200 |
| GET `orders` (tanpa filter) | 403 | 403 | 200 |

## Bukti pengujian

| Tangkapan layar | Yang dibuktikan |
|---|---|
| `docs/01-admin-kelola-produk.png` | halaman admin tampil setelah login (peran dibaca dari `users/{uid}`) |
| `docs/02-form-validasi-harga.png` | validasi `Harga harus lebih dari 0.` + border merah |
| `docs/03-form-terisi.png` | formulir siap simpan |
| `docs/04-admin-setelah-simpan.png` | dokumen baru langsung muncul (StreamBuilder) |
| `docs/05-login-pelanggan.png` | halaman masuk email/kata sandi |
| `docs/06-katalog-pelanggan.png` | katalog waktu nyata, pencarian, chip kategori, navigasi bawah |
| `docs/07-login-terisi.png` | kredensial terisi |
| `docs/08-filter-kategori-audio.png` | kueri `where('category', isEqualTo: ...)` |
| `docs/09-pesan-produk.png` | penulisan dokumen `orders` + SnackBar konfirmasi |
| `docs/10-tab-pesanan.png` | pesanan milik pengguna terbaca dari Firestore |
| `docs/11-tab-akun.png` | profil + badge peran |
| `docs/12-setelah-keluar.png` | tombol keluar pada tab Akun (sesi berakhir) |
| `docs/13-login-error-kata-sandi.png` | pesan ramah `Kata sandi salah. Coba lagi.` + border merah |
| `docs/14-emulator-ui-firestore.png` | dokumen `products/produk-01` terlihat di Emulator UI |
| `docs/15-emulator-ui-users.png` | dokumen `users/{uid}` dengan `role: "admin"` |
| `docs/16-akses-hp-ip-lan.png` | katalog terbuka lewat `http://<IP-LAPTOP>:5000` (akses dari HP) |

## Catatan teknis

- Target build: **web** (hosting emulator). `firebase_core` belum mendukung Windows desktop.
- `firebase_options.dart` tidak dipakai karena project `demo-rak` khusus emulator:
  opsi Firebase ditulis langsung di `main.dart`.
- `useFirestoreEmulator`/`useAuthEmulator` memakai `127.0.0.1` (bukan `localhost`) agar
  tidak menunggu percobaan IPv6 `::1` yang tidak dilayani emulator.
- Pita peringatan "Running in emulator mode" disembunyikan lewat CSS di `web/index.html`
  supaya tidak menutupi navigasi bawah saat demo.
