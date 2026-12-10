import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/quran_meta.dart';
import 'reader_screen.dart';

class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _q = TextEditingController();

  void _open(int s, int a) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, initialAyah: a)));

  /// Pencarian: nama surah, nomor surah, atau "surah:ayat" (mis. 2:255, kahfi 10).
  ({List<int> surahs, (int, int)? direct}) _search(String q) {
    final t = q.trim().toLowerCase();
    if (t.isEmpty) return (surahs: List.generate(114, (i) => i + 1), direct: null);
    final m = RegExp(r'^(\d{1,3})\s*[:.\s]\s*(\d{1,3})$').firstMatch(t);
    if (m != null) {
      final s = int.parse(m.group(1)!), a = int.parse(m.group(2)!);
      if (QuranMeta.isValid(s, a)) return (surahs: [s], direct: (s, a));
    }
    String norm(String x) => x.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), '');
    final parts = t.split(RegExp(r'\s+'));
    final namePart = norm(parts.first);
    final ayahPart = parts.length > 1 ? int.tryParse(parts.last) : null;
    final res = <int>[];
    for (var s = 1; s <= 114; s++) {
      final n = norm(QuranMeta.surahNames[s - 1]);
      if (s.toString() == t || n.contains(namePart) ||
          n.replaceFirst(RegExp(r'^(al|an|ar|as|asy|at|az|ad)'), '').startsWith(namePart)) {
        res.add(s);
      }
    }
    (int, int)? direct;
    if (res.length == 1 && ayahPart != null && QuranMeta.isValid(res.first, ayahPart)) {
      direct = (res.first, ayahPart);
    }
    return (surahs: res, direct: direct);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final res = _search(_q.text);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mushaf Al-Qur\'an'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Surah'),
            Tab(text: 'Juz'),
            Tab(text: 'Bookmark'),
          ]),
        ),
        body: TabBarView(children: [
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                controller: _q,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari surah atau ayat, mis. "kahfi", "2:255", "yasin 9"',
                ),
              ),
            ),
            if (res.direct != null)
              ListTile(
                leading: const Icon(Icons.arrow_forward),
                title: Text(
                    'Buka ${QuranMeta.surahNames[res.direct!.$1 - 1]} ayat ${res.direct!.$2}'),
                onTap: () => _open(res.direct!.$1, res.direct!.$2),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: res.surahs.length,
                itemBuilder: (context, i) {
                  final n = res.surahs[i];
                  return ListTile(
                    leading: CircleAvatar(child: Text('$n')),
                    title: Text(QuranMeta.surahNames[n - 1]),
                    subtitle: Text(
                        '${QuranMeta.ayahCounts[n - 1]} ayat · Juz ${QuranMeta.juzOf(n, 1)}'),
                    onTap: () => _open(n, 1),
                  );
                },
              ),
            ),
          ]),
          ListView.builder(
            itemCount: 30,
            itemBuilder: (context, i) {
              final j = i + 1;
              final st = QuranMeta.juzStart(j);
              final en = QuranMeta.juzEnd(j);
              return ListTile(
                leading: CircleAvatar(child: Text('$j')),
                title: Text('Juz $j'),
                subtitle: Text(
                    '${QuranMeta.surahNames[st.$1 - 1]} ${st.$2} – ${QuranMeta.surahNames[en.$1 - 1]} ${en.$2}'),
                onTap: () => _open(st.$1, st.$2),
              );
            },
          ),
          s.activeBookmarks.isEmpty
              ? const Center(child: Text('Belum ada bookmark.'))
              : ListView(children: [
                  for (final b in s.activeBookmarks)
                    ListTile(
                      leading: const Icon(Icons.bookmark),
                      title: Text('${QuranMeta.surahNames[b.surah - 1]} : ${b.ayah}'),
                      subtitle: Text('Juz ${QuranMeta.juzOf(b.surah, b.ayah)}'),
                      onTap: () => _open(b.surah, b.ayah),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => s.toggleBookmark(b.surah, b.ayah),
                      ),
                    ),
                ]),
        ]),
      ),
    );
  }
}
