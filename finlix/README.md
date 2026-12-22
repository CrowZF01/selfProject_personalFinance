# FinLix

Aplikasi pencatat keuangan pribadi (Flutter, data offline SQLite) dengan maskot shiba inu
dan tampilan "Shiba Pastel" (kaca cair, latar bergerak, mode gelap *black and tan*).

## Menjalankan

```
flutter pub get
flutter run -d chrome --web-port=8080   # web
flutter run                             # HP Android yang tersambung
flutter analyze && flutter test
```

## Rencana: aplikasi yang terasa "hidup"

Prinsipnya: aplikasi terasa hidup kalau **bereaksi terhadap pengguna** (tahu kondisi keuangan,
merespons setiap aksi, menghemat waktu), bukan sekadar banyak animasi.

### 1. Shiba punya mood sesuai kondisi keuangan
- [x] Pose baru: mengintip cemas (alis turun + keringat) dan mengintip ngantuk (`lib/core/art/shiba_art.dart`).
- [x] `ShibaMoodEngine` (`lib/core/logic/shiba_mood.dart`) memilih pose + gelembung bicara di Home:
      belum ada transaksi → menyambut; lewat budget / >= 80% → cemas; belum catat hari ini → ngantuk;
      gajian <= 3 hari → hitung mundur; satu kategori >= 4x seminggu → komentar; < 50% budget → memuji.
- [x] Mood juga di layar lain: Analitik (shiba merayakan bila minggu ini >= 10% lebih hemat), Pot (menyemangati pot yang sudah >= 80%).
- [x] Shiba merayakan streak >= 7 hari (gelembung Home + shiba rayakan di kartu streak Profil).

### 2. Respons saat berinteraksi (micro-interaction)
- [x] Shiba bisa diketuk (Home, Catat): melompat, bergoyang, tersenyum, tiga jejak kaki melayang,
      gelembung berganti kalimat acak; bernapas pelan saat diam (`lib/widgets/reactive_shiba.dart`).
- [x] Jejak kaki shiba di setiap ketukan, di semua layar dan dialog (`lib/widgets/paw_tap_layer.dart`);
      bisa dimatikan di Profil → "Efek jejak kaki".
- [x] Getaran halus di keypad, pilih kategori, simpan, ketuk shiba, top-up pot (`lib/core/utils/haptics.dart`, ikut sakelar "Sentuhan Haptik" di Profil; baru terasa di HP).
- [x] Top-up pot: koin emas jatuh ke toples lalu cairan naik (`PotJar`). Saldo Home sudah berhitung naik/turun (`AnimatedAmount`).
- [ ] Nominal "terbang" dari layar Catat ke kartu saldo Home (butuh animasi lintas halaman, nanti).
- [x] Kartu yang bisa diketuk sedikit mengecil saat ditekan (`GlassCard`).

### 3. Mencatat lebih cepat (quality of life)
- [x] Ingat kategori pengeluaran & dompet terakhir dipakai (setting `last_category_expense`/`last_category_income`/`last_account_id`).
- [x] Transaksi cepat: 4 kombinasi kategori+nominal paling sering (>= 2x dalam 90 hari) jadi chip di layar Catat; sekali ketuk mengisi kategori & nominal.
- [x] Saran nominal = nominal terakhir kategori itu; angka pertama yang diketik menggantikannya.
- [x] Hapus transaksi langsung dengan tombol **Urungkan** di snackbar (5 detik), tanpa dialog konfirmasi.

### 3b. Shiba lebih beranimasi (acuan: mockup "Gerak shiba" & "Gerak antarmuka" di kanvas desain)
- [x] Gerak idle lebih sering: tiap 2-5 detik shiba bergerak sendiri (lompat, miring, **geleng kepala**, kibas ekor);
      pose cemas lebih sering menggeleng; pose ngantuk hanya bernapas + huruf "z" melayang.
- [x] **Ekor bergoyang** (pelan saat tenang, cepat saat senang) dan **kepala menggeleng sendiri**: pose badan penuh
      dipecah jadi lapisan ekor/badan/kepala/kaki (`ShibaArt.parts`), dipakai `ReactiveShiba`.
- [x] Ketuk 5x cepat: melompat tiga kali (tanpa berputar) + konfeti (`lib/widgets/confetti_burst.dart`).
- [x] **Model shiba kedua** di semua layar, stiker, splash, dan ikon aplikasi ("Intip koin"): `ShibaArt`, palet `ShibaCoat`.
- [x] **Shiba berjalan dari samping** melintasi layar di atas bilah navigasi tiap 20-42 detik, pertama kali ±8 detik
      setelah aplikasi dibuka (`lib/widgets/walking_shiba.dart`): digambar `ShibaWalkPainter`
      (`lib/core/art/shiba_walk.dart`), telapak diam saat menapak, kecepatan mengikuti langkah.
      Berhenti saat mode hemat baterai.
- [x] Bilah navigasi: ikon tab membal saat dipilih; tombol + menciut, plus berputar 90 derajat, cincin menyebar.
- [x] Pergantian tab memudar sambil naik tipis. Konfeti saat transaksi baru tersimpan dan saat pot baru tercapai.
- [x] Shiba hidup juga di tampilan kosong (Home, Analitik, Pot, Dompet), kartu insight Analitik, catatan Pot, dan Profil.
- [ ] Kartu masuk bertahap di semua layar (baru Home yang memakai `FadeInSlide`).

### 4. Insight yang berbicara seperti manusia
- [x] Rekap mingguan di kartu "Kata Shiba" Analitik: 7 hari terakhir vs 7 hari sebelumnya (`WeeklyRecap`).
- [ ] Pengingat malam bila belum mencatat (butuh notifikasi sistem, roadmap Tahap 4).

### 5. Sebelum masuk Home
- [x] Ikon aplikasi shiba: Android (adaptif, plus ikon bertema Android 13+) dan web.
- [x] Splash shiba terang/gelap mengikuti mode HP (`android/app/src/main/res`).
- [x] Animasi pembuka 1,4 detik, ketuk untuk melewati (`lib/screens/startup/splash_intro.dart`).
- [x] Perkenalan sekali saja untuk aplikasi kosong: bahasa, tema, pulihkan backup, nama, saldo awal, tanggal gajian
      (`lib/screens/startup/onboarding_screen.dart`, aturan tampil di `lib/core/logic/first_run.dart`).
      Mencoba ulang di Chrome: jalankan dengan port lain, mis. `--web-port=8090` (database kosong).

## Roadmap fungsional
- Tahap 3: kategori kustom
- Tahap 4: transaksi berulang + notifikasi sistem
- Tahap 5: PIN / biometrik sungguhan
- Tahap 6: backup ke cloud
- Android: uji di HP sungguhan, keystore, build rilis, backup → install ulang → restore
