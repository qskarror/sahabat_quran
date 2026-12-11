import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/mushaf_data.dart';
import '../../data/quran_meta.dart';
import 'page_reader_screen.dart';
import 'reader_screen.dart';

class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _q = TextEditingController();
  bool _pageMode = true; // true = mushaf per halaman, false = per ayat + terjemahan

  Future<void> _open(int s, int a) async {
    if (_pageMode) {
      final m = await MushafData.load();
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PageReaderScreen(
                  initialPage: m.pageOf(s, a), highlight: a > 1 ? (s, a) : null)));
    } else {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, initialAyah: a)));
    }
  }

  void _openPage(int page) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => PageReaderScreen(initialPage: page)));

  /// Pencarian: nama surah, nomor surah, "surah:ayat" (2:255), "yasin 9", "hal 50".
  ({List<int> surahs, (int, int)? direct, int? page}) _search(String q) {
    final t = q.trim().toLowerCase();
    if (t.isEmpty) return (surahs: List.generate(114, (i) => i + 1), direct: null, page: null);
    final pm = RegExp(r'^(hal|halaman|page|p)\.?\s*(\d{1,3})$').firstMatch(t);
    if (pm != null) {
      final p = int.parse(pm.group(2)!);
      if (p >= 1 && p <= 604) return (surahs: <int>[], direct: null, page: p);
    }
    final m = RegExp(r'^(\d{1,3})\s*[:.\s]\s*(\d{1,3})$').firstMatch(t);
    if (m != null) {
      final s = int.parse(m.group(1)!), a = int.parse(m.group(2)!);
      if (QuranMeta.isValid(s, a)) return (surahs: [s], direct: (s, a), page: null);
    }
    String norm(String x) => x.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), '');
    final parts = t.split(RegExp(r'\s+'));
    final namePart = norm(parts.first);
    final ayahPart = parts.length > 1 ? int.tryParse(parts.last) : null;
    final res = <int>[];
    for (var s = 1; s <= 114; s++) {
      final n = norm(QuranMeta.surahNames[s - 1]);
      if (s.toString() == t ||
          n.contains(namePart) ||
          n.replaceFirst(RegExp(r'^(al|an|ar|as|asy|at|az|ad)'), '').startsWith(namePart)) {
        res.add(s);
      }
    }
    (int, int)? direct;
    if (res.length == 1 && ayahPart != null && QuranMeta.isValid(res.first, ayahPart)) {
      direct = (res.first, ayahPart);
    }
    return (surahs: res, direct: direct, page: null);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final res = _search(_q.text);
    final th = Theme.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Al-Qur\'an'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: true, icon: Icon(Icons.auto_stories_rounded), label: Text('Mushaf')),
                  ButtonSegment(value: false, icon: Icon(Icons.translate_rounded), label: Text('Terjemah')),
                ],
                selected: {_pageMode},
                onSelectionChanged: (v) => setState(() => _pageMode = v.first),
              ),
            ),
          ],
          bottom: const TabBar(tabs: [
            Tab(text: 'Surah'),
            Tab(text: 'Juz'),
            Tab(text: 'Bookmark'),
          ]),
        ),
        body: TabBarView(children: [
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: res.surahs.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SearchBar(
                      controller: _q,
                      elevation: const WidgetStatePropertyAll(0),
                      leading: const Icon(Icons.search_rounded),
                      hintText: 'Cari surah, "2:255", "yasin 9", "hal 50"',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (s.settings.lastPage != null && _q.text.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Card(
                        color: th.colorScheme.primaryContainer,
                        child: ListTile(
                          leading: const Icon(Icons.bookmark_rounded),
                          title: const Text('Lanjutkan membaca'),
                          subtitle: Text('Halaman ${s.settings.lastPage}'),
                          trailing: const Icon(Icons.arrow_forward_rounded),
                          onTap: () => _openPage(s.settings.lastPage!),
                        ),
                      ),
                    ),
                  if (res.page != null)
                    ListTile(
                      leading: const Icon(Icons.menu_book_rounded),
                      title: Text('Buka halaman ${res.page}'),
                      onTap: () => _openPage(res.page!),
                    ),
                  if (res.direct != null)
                    ListTile(
                      leading: const Icon(Icons.arrow_forward_rounded),
                      title: Text(
                          'Buka ${QuranMeta.surahNames[res.direct!.$1 - 1]} ayat ${res.direct!.$2}'),
                      onTap: () => _open(res.direct!.$1, res.direct!.$2),
                    ),
                ]);
              }
              final n = res.surahs[i - 1];
              return ListTile(
                leading: _NumberBadge(n),
                title: Text(QuranMeta.surahNames[n - 1],
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${QuranMeta.ayahCounts[n - 1]} ayat · Juz ${QuranMeta.juzOf(n, 1)}'),
                trailing: Text(
                  String.fromCharCode(0xE000 + int.parse(n.toString().padLeft(3, '0'), radix: 16)),
                  style: TextStyle(fontFamily: 'SuraNames', fontSize: 30, color: th.colorScheme.primary),
                ),
                onTap: () => _open(n, 1),
              );
            },
          ),
          ListView.builder(
            itemCount: 30,
            itemBuilder: (context, i) {
              final j = i + 1;
              final st = QuranMeta.juzStart(j);
              final en = QuranMeta.juzEnd(j);
              return ListTile(
                leading: _NumberBadge(j),
                title: Text('Juz $j', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${QuranMeta.surahNames[st.$1 - 1]} ${st.$2} – ${QuranMeta.surahNames[en.$1 - 1]} ${en.$2}'),
                trailing: Text('hal. ${MushafData.juzStartPage(j)}', style: th.textTheme.labelMedium),
                onTap: () => _pageMode ? _openPage(MushafData.juzStartPage(j)) : _open(st.$1, st.$2),
              );
            },
          ),
          s.activeBookmarks.isEmpty
              ? const Center(child: Text('Belum ada bookmark.'))
              : ListView(children: [
                  for (final b in s.activeBookmarks)
                    ListTile(
                      leading: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
                      title: Text('${QuranMeta.surahNames[b.surah - 1]} : ${b.ayah}'),
                      subtitle: Text('Juz ${QuranMeta.juzOf(b.surah, b.ayah)}'),
                      onTap: () => _open(b.surah, b.ayah),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => s.toggleBookmark(b.surah, b.ayah),
                      ),
                    ),
                ]),
        ]),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.n);
  final int n;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(alignment: Alignment.center, children: [
        CustomPaint(size: const Size(40, 40), painter: StarOrnament(c)),
        Text('$n', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c)),
      ]),
    );
  }
}
