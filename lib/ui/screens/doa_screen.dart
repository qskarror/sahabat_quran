import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/quran_meta.dart';
import '../../data/quran_source.dart';
import 'reader_screen.dart';

/// Doa harian.
/// Prinsip akurasi: aplikasi TIDAK menyimpan teks Arab doa yang diketik
/// manual. Setiap doa di sini adalah ayat Al-Qur'an yang dirujuk dengan
/// nomor surah:ayat, lalu teks Arab & terjemahannya dimuat dari sumber
/// mushaf yang sama (Tanzil / Kemenag). Doa dari hadis dapat ditambahkan
/// admin lewat tabel `doa_content` setelah diverifikasi (Tahap 5).
class DoaItem {
  const DoaItem(this.title, this.surah, this.ayahFrom, this.ayahTo, this.note);
  final String title;
  final int surah, ayahFrom, ayahTo;
  final String note;
}

const doaList = [
  DoaItem(
      'Sebelum membaca Al-Qur\'an: memohon perlindungan (ta\'awudz)', 16, 98, 98,
      'Ayat ini memerintahkan memohon perlindungan kepada Allah dari setan sebelum membaca Al-Qur\'an.'),
  DoaItem('Doa memohon kemudahan dan kelapangan', 20, 25, 28,
      'Doa Nabi Musa ‘alaihissalam.'),
  DoaItem('Doa memohon tambahan ilmu', 20, 114, 114,
      'Doa terdapat pada bagian akhir ayat.'),
  DoaItem('Doa agar hati tetap istiqamah', 3, 8, 8, ''),
  DoaItem('Doa kebaikan dunia dan akhirat', 2, 201, 201, ''),
  DoaItem('Setelah membaca: memohon amal diterima', 2, 127, 127,
      'Doa terdapat pada bagian akhir ayat; sering dibaca setelah beramal, termasuk tilawah.'),
];

class DoaScreen extends StatelessWidget {
  const DoaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doa harian')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final d in doaList) _DoaCard(item: d),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'Teks Arab dan terjemahan dimuat langsung dari sumber mushaf yang sama '
            'dengan menu Mushaf, sehingga dapat diverifikasi dengan rujukan ayatnya.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ]),
    );
  }
}

class _DoaCard extends StatefulWidget {
  const _DoaCard({required this.item});
  final DoaItem item;

  @override
  State<_DoaCard> createState() => _DoaCardState();
}

class _DoaCardState extends State<_DoaCard> {
  Future<SurahText>? _f;

  @override
  Widget build(BuildContext context) {
    final d = widget.item;
    final s = context.watch<AppState>();
    final ref = 'QS ${QuranMeta.surahNames[d.surah - 1]} (${d.surah}): '
        '${d.ayahFrom}${d.ayahTo != d.ayahFrom ? '–${d.ayahTo}' : ''}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text(d.title),
        subtitle: Text(ref),
        onExpansionChanged: (o) {
          if (o && _f == null) setState(() => _f = s.quran.surah(d.surah));
        },
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          FutureBuilder<SurahText>(
            future: _f,
            builder: (context, snap) {
              if (snap.hasError) return Text('${snap.error}');
              if (!snap.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(12), child: CircularProgressIndicator());
              }
              final ayat = snap.data!.ayat.sublist(d.ayahFrom - 1, d.ayahTo);
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final a in ayat) ...[
                  Text(a.arabic,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: s.settings.arabicSize,
                          height: 2)),
                  const SizedBox(height: 6),
                  Text('${a.number}. ${a.translation}'),
                  const SizedBox(height: 10),
                ],
                if (d.note.isNotEmpty)
                  Text(d.note, style: Theme.of(context).textTheme.bodySmall),
                Text('Sumber: $ref · ${snap.data!.source}',
                    style: Theme.of(context).textTheme.labelSmall),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ReaderScreen(surah: d.surah, initialAyah: d.ayahFrom))),
                    child: const Text('Buka di mushaf'),
                  ),
                ),
              ]);
            },
          ),
        ],
      ),
    );
  }
}
