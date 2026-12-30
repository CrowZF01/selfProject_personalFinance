# FinLix

Aplikasi pencatat keuangan pribadi dengan teman seekor shiba inu. Dibuat dengan Flutter, semua data
tersimpan di perangkat sendiri: tanpa akun dan tanpa server.

**[Coba di browser](https://finlix-three.vercel.app)**. Datanya hanya ada di browser yang kamu pakai, dan hilang kalau data
situsnya dihapus.

![Lima layar FinLix: Home, Catat Transaksi, Analitik, Pot Tabungan, dan Home mode gelap](docs/pratinjau.webp)

<sub>Gambar rancangan tampilan dengan data contoh, bukan data asli.</sub>

**Versi 1.2.0** · Android dan web (Chrome) · Bahasa Indonesia dan Inggris · Rupiah dan dolar AS

## Fitur

### Mencatat
- Pengeluaran dan pemasukan dengan keypad besar, saran nominal, dan tombol cepat untuk catatan yang sering diulang.
- Beberapa dompet (tunai, bank, e-wallet) lengkap dengan transfer antar dompet.
- Kategori buatan sendiri.
- Transaksi berulang, dicatat otomatis saat aplikasi dibuka, termasuk yang terlewat.
- Foto struk, satu untuk tiap transaksi.
- Hapus transaksi bisa diurungkan.

### Merencanakan
- Budget per periode gajian, dan batas untuk tiap kategori.
- **Aman dipakai hari ini**: sisa budget dikurangi tagihan yang akan datang, dibagi hari yang tersisa.
- Pot tabungan dengan target dan tanggal, diisi dari dompet yang dipilih.

### Memahami
- Grafik donat dan mingguan, rincian kategori, serta kalender pengeluaran.
- Rekap periode bergaya cerita yang bisa disimpan sebagai gambar.

### Shiba
- Suasana hatinya mengikuti kondisi keuangan, dan mangkuknya terisi saat ada transaksi dicatat.
- Kegiatannya mengikuti waktu: menguap di pagi hari, bermain bola di siang hari, tidur di malam hari.
- Nama, warna bulu, dan aksesorinya bisa diganti. Semuanya terbuka sejak awal.
- Punya hiasan khusus di hari tertentu, misalnya 17 Agustus dan tahun baru.

### Keamanan dan data
- Kunci aplikasi dengan PIN 6 angka dan sidik jari. Yang dikunci adalah tampilannya; file database tidak dienkripsi.
- Backup dan pulihkan lewat file JSON (termasuk foto struk), serta ekspor transaksi ke CSV.
  File backup juga tidak dienkripsi, jadi simpan di tempat yang aman.

### Khusus Android
- Widget layar utama berisi angka "Aman dipakai hari ini" dan tombol catat cepat.
- Notifikasi pengingat mencatat, gajian, tagihan, budget, dan backup. Mati sampai dinyalakan di Profil.

## Menjalankan

Perlu [Flutter](https://docs.flutter.dev/get-started/install) dengan Dart 3.13.4 atau lebih baru.

```sh
cd finlix
flutter pub get
flutter run -d chrome --web-port=8080   # di browser
flutter run                             # di HP Android yang tersambung
```

Di browser, data tersimpan per alamat. Pakai port yang sama supaya datanya tetap muncul.

Memeriksa kode dan menjalankan tes:

```sh
flutter analyze
flutter test
```

## Memasang di HP Android

```sh
cd finlix
flutter build apk --release
```

Hasilnya ada di `finlix/build/app/outputs/flutter-apk/app-release.apk`. Memasangnya di atas versi lama tidak
menghapus data, selama kedua APK ditandatangani dengan kunci yang sama.

<details>
<summary>Membuat kunci rilis sendiri (sekali saja)</summary>

Tanpa kunci sendiri, APK ditandatangani dengan kunci debug milik laptop yang membangunnya. Kalau kunci itu
hilang, aplikasi di HP tidak bisa diperbarui tanpa dihapus dulu.

```sh
cd finlix
powershell -ExecutionPolicy Bypass -File android\buat-kunci-rilis.ps1
```

Setelah kunci berganti, sekali itu saja: buat backup dari Profil, simpan filenya di luar HP, hapus aplikasi
lama, pasang APK baru, lalu pulihkan backup.

Simpan salinan `android/app/finlix-release.jks` dan `android/key.properties` di tempat aman. Keduanya sudah
diabaikan git dan tidak boleh diunggah.

</details>

## Susunan kode

| Folder di `finlix/lib` | Isi |
| --- | --- |
| `screens/` | Halaman: Home, Analitik, Pot, Profil, catat transaksi, dompet, budget, kunci, pembuka |
| `widgets/` | Komponen bersama: kartu kaca, bilah navigasi, shiba, latar jejak kaki |
| `core/database/` | Database SQLite dan perpindahan versinya |
| `core/logic/` | Aturan hitung: budget harian, transaksi berulang, suasana hati shiba |
| `core/services/` | Backup, notifikasi, kunci aplikasi, widget Android |
| `core/art/` | Gambar shiba, aksesori, dan ikon, semuanya digambar lewat kode |
| `core/l10n/` | Teks bahasa Indonesia dan Inggris |
| `models/` | Bentuk data: transaksi, dompet, kategori, pot |

Pustaka utama: `sqflite`, `fl_chart`, `flutter_svg`, `flutter_local_notifications`, dan `image_picker`.

## Belum ada

- Backup otomatis ke cloud.
- Pengujian di iOS, Windows, macOS, dan Linux. Foldernya bawaan Flutter dan belum pernah dicoba.
