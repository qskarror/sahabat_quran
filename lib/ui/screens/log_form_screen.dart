import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';
import '../widgets/common.dart';

/// Form catat / koreksi bacaan.
class LogFormScreen extends StatefulWidget {
  const LogFormScreen({
    super.key,
    this.existing,
    this.prefillStart,
    this.prefillEnd,
    this.prefillMinutes,
    this.prefillPages,
    this.initialDate,
    this.source = 'manual',
  });
  final ReadingLog? existing;
  final (int, int)? prefillStart;
  final (int, int)? prefillEnd;
  final int? prefillMinutes;
  final double? prefillPages;
  final DateTime? initialDate;
  final String source;

  @override
  State<LogFormScreen> createState() => _LogFormScreenState();
}

class _LogFormScreenState extends State<LogFormScreen> {
  late DateTime _date;
  late TimeOfDay _time;
  late int s1, a1, s2, a2;
  final _pages = TextEditingController();
  final _minutes = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final st = context.read<AppState>();
    if (e != null) {
      _date = parseDateKey(e.date);
      final tp = e.time.split(':');
      _time = TimeOfDay(hour: int.parse(tp[0]), minute: int.parse(tp[1]));
      s1 = e.surahStart;
      a1 = e.ayahStart;
      s2 = e.surahEnd;
      a2 = e.ayahEnd;
      _pages.text = e.pages?.toString() ?? '';
      _minutes.text = e.minutes?.toString() ?? '';
      _note.text = e.note;
    } else {
      _date = widget.initialDate ?? DateTime.now();
      _time = TimeOfDay.now();
      final start = widget.prefillStart ?? st.suggestedStart();
      s1 = start.$1;
      a1 = start.$2;
      final end = widget.prefillEnd ?? _endOfJuzFrom(s1, a1);
      s2 = end.$1;
      a2 = end.$2;
      if (widget.prefillPages != null) {
        _pages.text = widget.prefillPages!.toStringAsFixed(0);
      }
      if (widget.prefillMinutes != null && widget.prefillMinutes! > 0) {
        _minutes.text = widget.prefillMinutes.toString();
      }
    }
  }

  (int, int) _endOfJuzFrom(int s, int a) => QuranMeta.juzEnd(QuranMeta.juzOf(s, a));

  void _setWholeJuz(int juz) {
    final st = QuranMeta.juzStart(juz);
    final en = QuranMeta.juzEnd(juz);
    setState(() {
      s1 = st.$1;
      a1 = st.$2;
      s2 = en.$1;
      a2 = en.$2;
    });
  }

  Future<void> _save() async {
    final st = context.read<AppState>();
    final pages = double.tryParse(_pages.text.replaceAll(',', '.'));
    final minutes = int.tryParse(_minutes.text);
    final date = dateKey(_date);
    final time =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    setState(() => _saving = true);
    try {
      final e = widget.existing;
      final log = e == null
          ? ReadingLog(
              id: newId(),
              date: date,
              time: time,
              surahStart: s1,
              ayahStart: a1,
              surahEnd: s2,
              ayahEnd: a2,
              pages: pages,
              minutes: minutes,
              source: widget.source,
              note: _note.text.trim(),
              createdAt: nowIso(),
              updatedAt: nowIso(),
            )
          : e.copyWith(
              date: date,
              time: time,
              surahStart: s1,
              ayahStart: a1,
              surahEnd: s2,
              ayahEnd: a2,
              pages: pages,
              clearPages: pages == null,
              minutes: minutes,
              clearMinutes: minutes == null,
              note: _note.text.trim(),
            );
      final completedBefore = st.result.completedCount;
      await st.saveLog(log);
      if (!mounted) return;
      final completedAfter = st.result.completedCount;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
          content: Text(completedAfter > completedBefore
              ? 'Alhamdulillah! Khatam ke-$completedAfter selesai. Semoga berkah.'
              : 'Bacaan tersimpan. Barakallahu fiik.')));
    } catch (err) {
      if (mounted) showSnack(context, 'Gagal menyimpan: $err');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus catatan ini?'),
        content: const Text('Progres khatam akan dihitung ulang otomatis.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<AppState>().deleteLog(widget.existing!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final juzEq = QuranMeta.juzEquivalent(s1, a1, s2, a2);
    final ayatCount = QuranMeta.rangeIndices(s1, a1, s2, a2).length;
    final wraps = QuranMeta.globalIndex(s2, a2) < QuranMeta.globalIndex(s1, a1);
    final t = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Catat bacaan' : 'Koreksi catatan'),
        actions: [
          if (widget.existing != null)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(DateFormat('d MMM y', 'id_ID').format(_date)),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _date = d);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.schedule),
              label: Text(_time.format(context)),
              onPressed: () async {
                final tm = await showTimePicker(context: context, initialTime: _time);
                if (tm != null) setState(() => _time = tm);
              },
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Text('Pilih cepat satu juz penuh:', style: t.textTheme.labelLarge),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var j = 1; j <= 30; j++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(label: Text('Juz $j'), onPressed: () => _setWholeJuz(j)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        SurahAyahPicker(
          label: 'Mulai dari',
          surah: s1,
          ayah: a1,
          onChanged: (s, a) => setState(() {
            s1 = s;
            a1 = a;
          }),
        ),
        const SizedBox(height: 16),
        SurahAyahPicker(
          label: 'Sampai',
          surah: s2,
          ayah: a2,
          onChanged: (s, a) => setState(() {
            s2 = s;
            a2 = a;
          }),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              '$ayatCount ayat · setara ${fmtNum(juzEq, digits: 2)} juz'
              ' · ±${fmtNum(juzEq * QuranMeta.pagesPerJuz)} halaman (perkiraan)'
              '${wraps ? '\nRentang melewati An-Nas lalu lanjut dari Al-Fatihah.' : ''}'
              '\nAyat yang sudah dibaca pada putaran khatam ini tidak dihitung ganda.',
              style: t.textTheme.bodySmall,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _pages,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Jumlah halaman', helperText: 'Kosongkan = perkiraan'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Durasi (menit)'),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.check),
          label: Text(widget.existing == null ? 'Simpan bacaan' : 'Simpan koreksi'),
        ),
      ]),
    );
  }
}
