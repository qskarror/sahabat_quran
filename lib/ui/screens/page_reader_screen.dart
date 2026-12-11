import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/mushaf_data.dart';
import '../../data/quran_meta.dart';
import '../audio_controller.dart';
import '../widgets/common.dart';
import 'log_form_screen.dart';
import 'notes_screen.dart';
import 'reader_screen.dart';

/// Mushaf per halaman — Mushaf Madinah 1405 H, 604 halaman, 15 baris.
/// Geser kanan/kiri untuk berpindah halaman (arah mushaf: kanan → kiri).
class PageReaderScreen extends StatefulWidget {
  const PageReaderScreen({super.key, this.initialPage = 1, this.highlight});
  final int initialPage;
  final (int, int)? highlight;

  @override
  State<PageReaderScreen> createState() => _PageReaderScreenState();
}

class _PageReaderScreenState extends State<PageReaderScreen> {
  late final PageController _pc;
  late int _page;
  late int _minPage, _maxPage;
  final _start = DateTime.now();
  (int, int)? _selected;
  bool _controls = true;
  bool _follow = false; // halaman ikut ayat yang sedang diputar
  (int, int)? _lastFollowed;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, MushafData.totalPages);
    _minPage = _maxPage = _page;
    _selected = widget.highlight;
    _pc = PageController(initialPage: _page - 1);
  }

  @override
  void dispose() {
    _pc.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onPage(int i) {
    final p = i + 1;
    setState(() {
      _page = p;
      if (p < _minPage) _minPage = p;
      if (p > _maxPage) _maxPage = p;
    });
    context.read<AppState>().setLastPage(p);
  }

  void _goTo(int page) => _pc.animateToPage(page - 1,
      duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  void _toggleControls() {
    setState(() => _controls = !_controls);
    SystemChrome.setEnabledSystemUIMode(
        _controls ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  Future<void> _jumpDialog() async {
    final c = TextEditingController(text: '$_page');
    final p = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ke halaman'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(helperText: '1 – 604'),
          onSubmitted: (v) => Navigator.pop(d, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(d, int.tryParse(c.text)),
              child: const Text('Buka')),
        ],
      ),
    );
    if (p != null && p >= 1 && p <= 604) _pc.jumpToPage(p - 1);
  }

  Future<void> _finish(MushafData m) async {
    final first = m.firstAyah(_minPage);
    final last = m.lastAyah(_maxPage);
    final mins = DateTime.now().difference(_start).inMinutes;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LogFormScreen(
          prefillStart: first,
          prefillEnd: last,
          prefillPages: (_maxPage - _minPage + 1).toDouble(),
          prefillMinutes: mins > 0 ? mins : null,
          source: 'app',
        ),
      ),
    );
  }

  void _ayahSheet(MushafData m, int s, int a) {
    setState(() => _selected = (s, a));
    final st = context.read<AppState>();
    final audio = context.read<AyahAudioController>();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('QS ${QuranMeta.surahNames[s - 1]} · Ayat $a',
              style: Theme.of(c).textTheme.titleMedium),
          Text('Juz ${QuranMeta.juzOf(s, a)} · Halaman ${m.pageOf(s, a)}',
              style: Theme.of(c).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            _action(c, Icons.play_circle_fill_rounded, 'Putar dari sini', () {
              _follow = true;
              audio.play(s, a, repeat: 1);
            }),
            _action(c, Icons.repeat_rounded, 'Ulangi ayat', () async {
              final n = await showDialog<int>(
                context: context,
                builder: (d) => SimpleDialog(
                  title: const Text('Ulangi setiap ayat'),
                  children: [
                    for (final n in [1, 3, 5, 7, 10, 20])
                      SimpleDialogOption(
                          onPressed: () => Navigator.pop(d, n), child: Text('$n×')),
                  ],
                ),
              );
              if (n != null) {
                _follow = true;
                audio.play(s, a, repeat: n);
              }
            }),
            _action(
                c,
                st.bookmarkAt(s, a) != null ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                st.bookmarkAt(s, a) != null ? 'Hapus bookmark' : 'Bookmark',
                () => st.toggleBookmark(s, a)),
            _action(c, Icons.flag_rounded, 'Terakhir dibaca', () {
              st.setLastRead(s, a, page: m.pageOf(s, a));
              showSnack(context, 'Ditandai sebagai bacaan terakhir.');
            }),
            _action(c, Icons.translate_rounded, 'Terjemahan', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, initialAyah: a)));
            }),
            _action(c, Icons.edit_note_rounded, 'Tadabbur', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => NoteFormScreen(surah: s, ayah: a)));
            }),
            _action(c, Icons.task_alt_rounded, 'Catat sampai sini', () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LogFormScreen(
                            prefillStart: m.firstAyah(_minPage),
                            prefillEnd: (s, a),
                            prefillPages: (_page - _minPage + 1).toDouble(),
                            source: 'app',
                          )));
            }),
          ]),
          const SizedBox(height: 16),
        ]),
      ),
    ).whenComplete(() {
      if (mounted && !_follow) setState(() => _selected = null);
    });
  }

  Widget _action(BuildContext c, IconData i, String label, VoidCallback onTap) => SizedBox(
        width: 96,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.pop(c);
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Theme.of(c).colorScheme.primaryContainer,
                child: Icon(i, color: Theme.of(c).colorScheme.primary),
              ),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );

  void _maybeFollow(MushafData m, AyahAudioController audio) {
    if (!_follow || !audio.active) return;
    final cur = (audio.surah!, audio.ayah!);
    if (cur == _lastFollowed) return;
    _lastFollowed = cur;
    final p = m.pageOf(cur.$1, cur.$2);
    if (p != _page) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goTo(p);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF14201B) : const Color(0xFFFFFCF2);
    return Scaffold(
      backgroundColor: paper,
      body: FutureBuilder<MushafData>(
        future: MushafData.load(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final m = snap.data!;
          final audio = context.watch<AyahAudioController>();
          _maybeFollow(m, audio);
          final first = m.firstAyah(_page);
          final juz = QuranMeta.juzOf(first.$1, first.$2);
          final playing = audio.active ? (audio.surah!, audio.ayah!) : null;
          return Stack(children: [
            PageView.builder(
              controller: _pc,
              reverse: true, // halaman berikutnya di sebelah kiri
              itemCount: MushafData.totalPages,
              onPageChanged: _onPage,
              itemBuilder: (context, i) => GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _toggleControls,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 38, 10, 30),
                    child: MushafPageView(
                      data: m,
                      page: i + 1,
                      selected: _selected,
                      playing: playing,
                      onAyahTap: (s, a) => _ayahSheet(m, s, a),
                    ),
                  ),
                ),
              ),
            ),
            // Keterangan atas & bawah (selalu tampil, seperti mushaf cetak)
            SafeArea(
              child: Column(children: [
                _InfoBar(
                  left: 'Juz $juz',
                  right: 'Surat ${QuranMeta.surahNames[first.$1 - 1]}',
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('$_page',
                      style: TextStyle(
                          color: dark ? Colors.white70 : Colors.black54,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            // Kontrol (ketuk halaman untuk menampilkan/menyembunyikan)
            AnimatedSlide(
              offset: _controls ? Offset.zero : const Offset(0, -1.2),
              duration: const Duration(milliseconds: 220),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(20),
                    color: Theme.of(context).colorScheme.surface,
                    child: Row(children: [
                      IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: () => Navigator.pop(context)),
                      Expanded(
                        child: InkWell(
                          onTap: _jumpDialog,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${QuranMeta.surahNames[first.$1 - 1]} · Juz $juz',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('Halaman $_page dari 604 · ketuk untuk pindah',
                                    style: Theme.of(context).textTheme.labelSmall),
                              ]),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Putar murottal halaman ini',
                        icon: const Icon(Icons.headphones_rounded),
                        onPressed: () {
                          _follow = true;
                          audio.play(first.$1, first.$2, repeat: 1);
                        },
                      ),
                      IconButton(
                        tooltip: 'Selesai & catat bacaan',
                        icon: const Icon(Icons.task_alt_rounded),
                        onPressed: () => _finish(m),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _InfoBar extends StatelessWidget {
  const _InfoBar({required this.left, required this.right});
  final String left, right;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54;
    final st = TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(children: [
        Text(right, style: st),
        const Spacer(),
        Text(left, style: st),
      ]),
    );
  }
}

/// Satu halaman mushaf (15 baris) yang dirender dengan font halaman QCF V1.
class MushafPageView extends StatefulWidget {
  const MushafPageView({
    super.key,
    required this.data,
    required this.page,
    this.selected,
    this.playing,
    this.onAyahTap,
  });
  final MushafData data;
  final int page;
  final (int, int)? selected;
  final (int, int)? playing;
  final void Function(int surah, int ayah)? onAyahTap;

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  late Future<void> _fonts;

  @override
  void initState() {
    super.initState();
    _fonts = _load();
  }

  Future<void> _load() async {
    final db = context.read<AppState>().db;
    await Future.wait([
      MushafData.ensureFont(db, widget.page),
      MushafData.ensureFont(db, MushafData.basmalaPage),
    ]);
    // Siapkan halaman tetangga di latar belakang.
    for (final p in [widget.page + 1, widget.page - 1]) {
      if (p >= 1 && p <= 604) MushafData.ensureFont(db, p).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _fonts,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        if (snap.hasError) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_rounded, size: 40),
              const SizedBox(height: 8),
              const Text('Halaman ini belum tersimpan.\nSambungkan internet sekali untuk mengunduhnya.',
                  textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => setState(() => _fonts = _load()),
                  child: const Text('Coba lagi')),
            ]),
          );
        }
        return LayoutBuilder(builder: (context, c) => _buildPage(context, c));
      },
    );
  }

  Widget _buildPage(BuildContext context, BoxConstraints c) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFEDE6D6) : const Color(0xFF1B1B1B);
    final lines = widget.data.pages[widget.page - 1];
    final opening = widget.page <= 2;
    final rows = opening ? lines.length + 2 : 15;
    final lineH = c.maxHeight / rows;
    final family = MushafData.fontFamily(widget.page);
    // Ukuran huruf: baris terpanjang di halaman ini dibuat pas selebar layar.
    const base = 100.0;
    var widest = 0.0;
    for (final l in lines) {
      if (l.type != LineType.text) continue;
      final tp = TextPainter(
          text: TextSpan(
              text: l.words.map((w) => w.glyph).join(),
              style: TextStyle(fontFamily: family, fontSize: base)),
          textDirection: TextDirection.rtl)
        ..layout();
      widest = math.max(widest, tp.width);
      tp.dispose();
    }
    final fitWidth = widest > 0 ? base * c.maxWidth * (opening ? 0.8 : 0.97) / widest : c.maxWidth / 19.5;
    final fontSize = math.min(fitWidth, lineH / 1.45);
    final style = TextStyle(fontFamily: family, fontSize: fontSize, color: ink, height: 1.45);

    Widget line(MushafLine l) {
      switch (l.type) {
        case LineType.header:
          return _SurahHeader(surah: l.surah, height: lineH * 0.86, dark: dark);
        case LineType.basmala:
          return Center(
            child: Text(widget.data.basmala,
                textDirection: TextDirection.rtl,
                style: style.copyWith(fontFamily: MushafData.fontFamily(MushafData.basmalaPage))),
          );
        case LineType.text:
          final words = <Widget>[];
          var natural = 0.0;
          for (final w in l.words) {
            final key = (w.surah, w.ayah);
            final isSel = widget.selected == key;
            final isPlay = widget.playing == key;
            final tp = TextPainter(
                text: TextSpan(text: w.glyph, style: style),
                textDirection: TextDirection.rtl)
              ..layout();
            natural += tp.width;
            tp.dispose();
            words.add(GestureDetector(
              onTap: () => widget.onAyahTap?.call(w.surah, w.ayah),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isPlay
                      ? AppColors.emerald.withValues(alpha: dark ? 0.45 : 0.18)
                      : isSel
                          ? const Color(0xFF7B8CDE).withValues(alpha: dark ? 0.45 : 0.25)
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(w.glyph, textDirection: TextDirection.rtl, style: style),
              ),
            ));
          }
          final fits = natural <= c.maxWidth;
          final row = Row(
            textDirection: TextDirection.rtl,
            mainAxisSize: fits && !opening ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: opening ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
            children: words,
          );
          return fits ? row : FittedBox(fit: BoxFit.scaleDown, child: row);
      }
    }

    return Column(
      mainAxisAlignment: opening ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
      children: [
        for (final l in lines)
          SizedBox(height: lineH, width: c.maxWidth, child: Center(child: line(l))),
      ],
    );
  }
}

/// Kepala surah: bingkai ornamen + kaligrafi nama surah (font nama surah).
class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surah, required this.height, required this.dark});
  final int surah;
  final double height;
  final bool dark;

  /// Glyph font nama surah bersifat kiri→kanan, jadi disusun
  /// [nama surah] [spasi] [سورة] agar terbaca "سورة …" dari kanan.
  static String glyph(int s) =>
      '${String.fromCharCode(0xE000 + int.parse(s.toString().padLeft(3, '0'), radix: 16))} \uE000';

  @override
  Widget build(BuildContext context) {
    final gold = dark ? const Color(0xFFD8B65A) : const Color(0xFFB08A2E);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: gold, width: 1.6),
        gradient: LinearGradient(colors: [
          gold.withValues(alpha: 0.05),
          gold.withValues(alpha: 0.18),
          gold.withValues(alpha: 0.05),
        ]),
      ),
      child: Row(children: [
        _ornament(gold),
        Expanded(
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(glyph(surah),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontFamily: 'SuraNames',
                      fontSize: height * 0.7,
                      color: dark ? const Color(0xFFEDE6D6) : const Color(0xFF1B1B1B))),
            ),
          ),
        ),
        _ornament(gold),
      ]),
    );
  }

  Widget _ornament(Color c) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: SizedBox(
          width: height * 0.6,
          height: height * 0.6,
          child: CustomPaint(painter: StarOrnament(c)),
        ),
      );
}
