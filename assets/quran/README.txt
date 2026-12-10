Letakkan berkas teks Tanzil di folder ini agar mushaf tersedia offline penuh
dan memakai Tanzil Quran Text sebagai sumber utama:

1. quran-uthmani.txt
   Unduh dari https://tanzil.net/download/
   Pilih: Quran Type = Uthmani, Output = Text (with aya numbers)
   (format per baris: surah|ayat|teks). JANGAN mengubah isi berkas;
   lisensi Tanzil mewajibkan teks tidak dimodifikasi dan menyertakan
   keterangan sumber.

2. id.indonesian.txt  (opsional, terjemahan Kemenag RI)
   Unduh dari https://tanzil.net/trans/  → Indonesian - Indonesian Ministry of Religious Affairs
   Format: "Text with aya numbers".

Aplikasi memverifikasi jumlah & urutan ayat setiap surah saat memuat.
Jika berkas tidak ada, aplikasi memakai API equran.id (Kemenag RI) dan
menyimpan hasilnya di SQLite untuk dibaca offline.
