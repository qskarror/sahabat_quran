import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/quran_meta.dart';
import '../../data/quran_source.dart';
import '../audio_controller.dart';
import '../widgets/common.dart';
import 'log_form_screen.dart';
import 'notes_screen.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.surah, this.initialAyah = 1});
  final int surah;
  final int initialAyah;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<(SurahText, String?)> _future;
  late int _firstShown;
  late final DateTime _sessionStart;
  int? _lastMarked;
  bool _fullscreen = false;
  late final AyahAudioController _audio;

  int get _surah => widget.surah;

  @override
  void initState() {
    super.initState();
    final st = context.read<AppState>();
    _firstShown = widget.initialAyah;
    _sessionStart = DateTime.now();
    _audio = AyahAudioController(Reciter.byId(st.settings.reciter));
    _future = _load();
  }

  Future<(SurahText, String?)> _load() async {
    final q = context.read<AppState>().quran;
    final text = await q.surah(_surah);
    String? basmala;
    if (_surah != 1 && _surah != 9) {
      try {
        basmala = (await q.surah(1)).ayat.first.arabic; // dari sumber, bukan diketik
      } catch (_) {}
      // Beberapa sumber sudah menyertakan basmalah di awal ayat 1.
      if (basmala != null && text.ayat.first.arabic.startsWith(basmala)) {
        basmala = null;
      }
    }
    return (text, basmala);
  }

  @override
  void dispose() {
    _audio.dispose();
    if (_fullscreen) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _toggleFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
    SystemChrome.setEnabledSystemUIMode(
        _fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  Future<void> _finishReading() async {
    final count = QuranMeta.ayahCounts[_surah - 1];
    final mins = DateTime.now().difference(_sessionStart).inMinutes;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LogFormScreen(
          prefillStart: (_surah, widget.initialAyah),
          prefillEnd: (_surah, _lastMarked ?? count),
          prefillMinutes: mins > 0 ? mins : null,
          source: 'app',
        ),
      ),
    );
  }

  void _displaySettings() {
    showModalBottomSheet(
      context: context,
      builder: (c) => Consumer<AppState>(builder: (c, s, _) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Ukuran teks Arab: ${s.settings.arabicSize.round()}'),
            Slider(
              min: 20,
              max: 48,
              value: s.settings.arabicSize,
              onChanged: (v) {
                s.settings.arabicSize = v;
                s.saveSettings();
              },
            ),
            Text('Ukuran terjemahan: ${s.settings.translationSize.round()}'),
            Slider(
              min: 12,
              max: 24,
              value: s.settings.translationSize,
              onChanged: (v) {
                s.settings.translationSize = v;
                s.saveSettings();
              },
            ),
            SwitchListTile(
              title: const Text('Tampilkan terjemahan'),
              value: s.settings.showTranslation,
              onChanged: (v) {
                s.settings.showTranslation = v;
                s.saveSettings();
              },
            ),
            DropdownButtonFormField<String>(
              value: s.settings.reciter,
              decoration: const InputDecoration(labelText: 'Qari'),
              items: [
                for (final r in Reciter.all)
                  DropdownMenuItem(value: r.id, child: Text(r.name)),
              ],
              onChanged: (v) {
                if (v == null) return;
                s.settings.reciter = v;
                _audio.reciter = Reciter.byId(v);
                s.saveSettings();
              },
            ),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = QuranMeta.surahNames[_surah - 1];
    return Scaffold(
      appBar: _fullscreen
          ? null
          : AppBar(
              title: Text('$_surah. $name'),
              actions: [
                IconButton(
                  tooltip: 'Putar surah',
                  icon: const Icon(Icons.headphones),
                  onPressed: () => _audio.play(_surah, _firstShown, continuous: true),
                ),
                IconButton(
                    tooltip: 'Tampilan',
                    icon: const Icon(Icons.text_fields),
                    onPressed: _displaySettings),
                IconButton(
                    tooltip: 'Layar penuh',
                    icon: const Icon(Icons.fullscreen),
                    onPressed: _toggleFullscreen),
              ],
            ),
      floatingActionButton: _fullscreen
          ? FloatingActionButton.small(
              onPressed: _toggleFullscreen, child: const Icon(Icons.fullscreen_exit))
          : FloatingActionButton.extended(
              onPressed: _finishReading,
              icon: const Icon(Icons.task_alt),
              label: const Text('Selesai & catat'),
            ),
      bottomNavigationBar: _AudioBar(audio: _audio),
      body: FutureBuilder<(SurahText, String?)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 12),
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: () => setState(() => _future = _load()),
                      child: const Text('Coba lagi')),
                ]),
              ),
            );
          }
          final (text, basmala) = snap.data!;
          final items = text.ayat.sublist(_firstShown - 1);
          final hasHeader = _firstShown > 1 || basmala != null;
          return SafeArea(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 120),
              itemCount: items.length + (hasHeader ? 1 : 0) + 1,
              itemBuilder: (context, i) {
                if (hasHeader && i == 0) {
                  return Column(children: [
                    if (_firstShown > 1)
                      TextButton.icon(
                        onPressed: () => setState(() => _firstShown = 1),
                        icon: const Icon(Icons.expand_less),
                        label: Text('Tampilkan ayat 1–${_firstShown - 1}'),
                      ),
                    if (_firstShown == 1 && basmala != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(basmala,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: s.settings.arabicSize, height: 2)),
                      ),
                  ]);
                }
                final idx = i - (hasHeader ? 1 : 0);
                if (idx == items.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(text.source,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall),
                  );
                }
                return _AyahCard(
                  ayah: items[idx],
                  audio: _audio,
                  marked: _lastMarked == items[idx].number,
                  onMark: () {
                    setState(() => _lastMarked = items[idx].number);
                    s.setLastRead(_surah, items[idx].number);
                    showSnack(context, 'Ditandai sebagai bacaan terakhir.');
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.ayah,
    required this.audio,
    required this.marked,
    required this.onMark,
  });
  final Ayah ayah;
  final AyahAudioController audio;
  final bool marked;
  final VoidCallback onMark;

  String _arabicDigits(int n) => n
      .toString()
      .split('')
      .map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)])
      .join();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final th = Theme.of(context);
    final bm = s.bookmarkAt(ayah.surah, ayah.number) != null;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final playingThis = audio.surah == ayah.surah && audio.ayah == ayah.number;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            color: playingThis
                ? th.colorScheme.primary.withValues(alpha: 0.08)
                : (marked ? AppColors.gold.withValues(alpha: 0.12) : null),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: th.colorScheme.primary.withValues(alpha: 0.12),
                    child: Text('${ayah.number}', style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(width: 6),
                  Text('Juz ${QuranMeta.juzOf(ayah.surah, ayah.number)}',
                      style: th.textTheme.labelSmall),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Putar ayat',
                    icon: Icon(playingThis && audio.playing
                        ? Icons.pause_circle
                        : Icons.play_circle_outline),
                    onPressed: () => playingThis && audio.playing
                        ? audio.pause()
                        : audio.play(ayah.surah, ayah.number, repeat: 1),
                  ),
                  PopupMenuButton<int>(
                    tooltip: 'Ulangi ayat',
                    icon: const Icon(Icons.repeat, size: 20),
                    onSelected: (n) => audio.play(ayah.surah, ayah.number, repeat: n),
                    itemBuilder: (_) => [
                      for (final n in [1, 3, 5, 7, 10, 20])
                        PopupMenuItem(value: n, child: Text('Ulangi $n×')),
                    ],
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Bookmark',
                    icon: Icon(bm ? Icons.bookmark : Icons.bookmark_border),
                    onPressed: () => s.toggleBookmark(ayah.surah, ayah.number),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'mark') onMark();
                      if (v == 'note') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => NoteFormScreen(
                                    surah: ayah.surah, ayah: ayah.number)));
                      }
                      if (v == 'copy') {
                        Clipboard.setData(ClipboardData(
                            text:
                                '${ayah.arabic}\n\n${ayah.translation}\n(QS ${QuranMeta.surahNames[ayah.surah - 1]}: ${ayah.number})'));
                        showSnack(context, 'Disalin.');
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'mark', child: Text('Tandai terakhir dibaca')),
                      PopupMenuItem(value: 'note', child: Text('Tulis tadabbur')),
                      PopupMenuItem(value: 'copy', child: Text('Salin ayat')),
                    ],
                  ),
                ]),
                const SizedBox(height: 8),
                Text(
                  '${ayah.arabic} ﴿${_arabicDigits(ayah.number)}﴾',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: s.settings.arabicSize, height: 2.1),
                ),
                if (s.settings.showTranslation && ayah.translation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('${ayah.number}. ${ayah.translation}',
                      style: TextStyle(
                          fontSize: s.settings.translationSize, height: 1.5)),
                ],
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _AudioBar extends StatelessWidget {
  const _AudioBar({required this.audio});
  final AyahAudioController audio;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        if (audio.surah == null && audio.error == null) return const SizedBox.shrink();
        return Material(
          elevation: 8,
          child: SafeArea(
            top: false,
            child: ListTile(
              leading: audio.loading
                  ? const SizedBox(
                      width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.graphic_eq),
              title: Text(audio.error ??
                  '${QuranMeta.surahNames[(audio.surah ?? 1) - 1]} : ${audio.ayah}'
                      '${audio.repeatEach > 1 ? ' · ulang ${audio.repeatEach}×' : ''}'),
              subtitle: Text(audio.reciter.name),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: Icon(audio.playing ? Icons.pause : Icons.play_arrow),
                  onPressed: () => audio.playing ? audio.pause() : audio.resume(),
                ),
                IconButton(icon: const Icon(Icons.stop), onPressed: audio.stop),
              ]),
            ),
          ),
        );
      },
    );
  }
}
