# SAHABAT KHATAM
**Teman Istiqamah Bersama Al-Qur'an** — aplikasi pendamping tilawah untuk Android, iOS, dan Web (Flutter + SQLite, tanpa server).

> “Tidak harus banyak, yang terpenting terus membaca, menjaga istiqamah, memahami, dan mengamalkan Al-Qur'an.”

## Status: MVP (Tahap 1–2 lengkap, sebagian Tahap 3–4)

| Fitur | Status |
|---|---|
| Dashboard (salam, nama, Hijriah & Masehi, target hari ini, progres, total juz, jumlah khatam, kalender mini, tombol baca & lanjutkan, pengingat berikutnya) | ✅ |
| Target fleksibel: juz / halaman / waktu / jumlah khatam / tanggal; ubah, jeda, buat baru, riwayat target | ✅ |
| Pencatatan bacaan manual & dari mushaf, koreksi & hapus catatan | ✅ |
| Penghitung khatam (berbasis 6.236 ayat, anti-hitung-ganda, riwayat khatam, progres per juz) | ✅ |
| **Mushaf per halaman** — Mushaf Madinah 1405 H (QCF V1), 604 halaman × 15 baris, geser kanan-kiri, kaligrafi kepala surah, sorot ayat, keterangan surah/juz & nomor halaman, ke halaman tertentu | ✅ |
| Mode terjemahan per ayat (font KFGQPC Uthmanic Hafs), pencarian (nama, `2:255`, `yasin 9`, `hal 50`), bookmark, terakhir dibaca, ukuran huruf, mode malam, layar penuh | ✅ |
| Murottal 5 qari: otomatis lanjut ke ayat & surah berikutnya, tetap berbunyi saat pindah layar / di latar belakang (kontrol di notifikasi), pemutar mini di semua layar, halaman mushaf ikut ayat yang dibaca, ulangi ayat 1–20× | ✅ |
| Kalender tilawah: tampilan **Masehi atau Hijriah**, rincian per tanggal | ✅ |
| Statistik: total juz/halaman/waktu/khatam, rata-rata harian & mingguan, konsistensi, grafik harian/mingguan/bulanan, target vs realisasi, khatam per bulan/tahun | ✅ |
| Tadabbur & catatan (privat, cari, ubah, hapus, kategori) | ✅ |
| Doa harian (dari ayat Al-Qur'an, teks dimuat dari sumber mushaf + rujukan) | ✅ |
| Pengingat (atur jam, pesan, aktif/nonaktif) | ⚠️ tampil di beranda; notifikasi sistem menyusul |
| Penyimpanan lokal SQLite di tiap perangkat, berfungsi offline | ✅ |
| Backup/pemulihan JSON, ekspor CSV riwayat & statistik, ekspor catatan | ✅ (via salin/tempel) |
| Hafalan & murajaah, panel admin (UI), FCM, jadwal salat otomatis | ⏳ Tahap berikutnya |

## Menjalankan

Prasyarat: Flutter **3.29+** (stable).

```bash
cd sahabat_khatam
# 1. Buat folder platform (tidak menimpa lib/)
flutter create . --project-name sahabat_khatam --platforms=android,ios,web
flutter pub get
# 2. Web: salin SQLite WASM untuk sqflite_common_ffi_web
dart run sqflite_common_ffi_web:setup
# 3. Uji logika khatam
flutter test
# 4. Jalankan (mode lokal, tanpa cloud)
flutter run            # Android/iOS
flutter run -d chrome  # Web
```

**Android release:** tambahkan izin internet di `android/app/src/main/AndroidManifest.xml` (di luar `<application>`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Penyimpanan data (tanpa akun & tanpa server)
- Semua data (target, catatan bacaan, khatam, bookmark, tadabbur, pengaturan) tersimpan di SQLite **di masing-masing perangkat**. Tidak ada login, tidak ada database online.
- Data antarperangkat tidak tersambung. Untuk pindah HP: **Lainnya → Backup & ekspor → Salin berkas backup**, simpan teksnya (catatan/email/Drive), lalu di perangkat baru pilih **Pulihkan dari backup**. Pemulihan aman diulang dan tidak menggandakan catatan.
- Internet hanya dipakai untuk mengunduh teks surah (bila Tanzil belum dibundel) dan memutar audio.
- Jika aplikasi dihapus atau data browser dibersihkan, data ikut terhapus. Lakukan backup berkala.

## Akurasi teks Al-Qur'an
- **Mushaf per halaman:** tata letak & kode glyph QCF V1 dari github.com/zonetecde/mushaf-layout. Dataset itu memiliki 5 kepala surah yang hilang/salah letak; diperbaiki dan diverifikasi oleh `tool/build_mushaf.py` (604 halaman × 15 baris, 114 kepala surah, 112 basmalah, 6.236 ayat berurutan) dan setiap glyph dicek ada di font halamannya. Font halaman QCF V1 (King Fahd Complex) diunduh dari repositori sumber terbuka quran.com saat halaman pertama kali dibuka, lalu tersimpan untuk offline (atau unduh semua di Lainnya → Mushaf offline). Detail lisensi: `assets/licenses/`.
- Tidak ada teks ayat/terjemahan yang dibuat AI atau diketik manual di kode.
- **Rekomendasi rilis:** taruh `quran-uthmani.txt` (Tanzil) dan `id.indonesian.txt` di `assets/quran/` (lihat README di folder itu). Bila ada, aplikasi memakai Tanzil sepenuhnya offline.
- Tanpa berkas itu, aplikasi memakai API equran.id (teks & terjemahan Kemenag RI) dan menyimpan per surah di SQLite.
- Setiap surah diverifikasi: jumlah dan urutan ayat harus cocok dengan metadata Tanzil (6.236 ayat); bila tidak, data ditolak.
- Doa harian hanya merujuk nomor ayat; teks Arabnya dimuat dari sumber mushaf yang sama.
- **Sebelum publikasi:** lakukan tashih teks (harakat, tanda waqaf, urutan) oleh pihak berwenang (mis. LPMQ Kemenag) dan pastikan izin penggunaan audio everyayah.com/qari.
- Font Arab: sebaiknya bundel font mushaf berlisensi (mis. KFGQPC Uthmanic Script HAFS atau LPMQ IsepMisbah) di `pubspec.yaml`; saat ini memakai font sistem.

## Cara kerja penghitungan
- Progres khatam disimpan sebagai **cakupan ayat** (6.236 bit) per putaran. Ayat yang sudah tercatat di putaran yang sama tidak menambah progres; khatam selesai tepat saat seluruh ayat tercakup, lalu putaran berikutnya dimulai.
- Semua catatan diputar ulang setiap kali ada perubahan, sehingga koreksi/hapus catatan otomatis memperbaiki hitungan khatam, kalender, dan statistik.
- "Juz dibaca" (aktivitas tilawah) menghitung semua bacaan termasuk mengulang; "progres khatam" hanya bacaan unik.
- Setara-juz dihitung per ayat (1/jumlah ayat dalam juz), sehingga satu juz penuh tepat bernilai 1,0. Halaman tanpa isian pengguna = perkiraan (604 halaman / 30 juz).
- Target 36× khatam = 1.080 juz. Target bertanggal: sisa juz ÷ sisa hari.

## Struktur
```
lib/
  core/      config, tema & ornamen, kalender Hijriah
  data/      models, SQLite lokal, sumber Qur'an, AppState
  domain/    khatam_engine (penghitung khatam), target_calc
  ui/        layar: beranda, mushaf+pembaca+audio, kalender, statistik,
             target, catatan bacaan, khatam, tadabbur, doa, backup, pengaturan
test/                 uji unit penghitung khatam & target
```

## Tahap berikutnya
1. Notifikasi pengingat (flutter_local_notifications + FCM) & jadwal salat berdasarkan lokasi.
2. Hafalan & murajaah (jadwal pengulangan, riwayat).
4. Unduh audio offline (setelah lisensi dikonfirmasi), berbagi berkas backup langsung (share sheet).
