import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';
import '../../domain/target_calc.dart';
import '../widgets/common.dart';

String _fmtDate(String k) => DateFormat('d MMM y', 'id_ID').format(parseDateKey(k));

String describeTarget(ReadingTarget t) {
  switch (t.type) {
    case TargetType.juz:
      return '${fmtNum(t.amount, digits: 2)} juz per hari';
    case TargetType.pages:
      return '${fmtNum(t.amount)} halaman per hari';
    case TargetType.minutes:
      return '${fmtNum(t.amount)} menit per hari';
    case TargetType.khatam:
      return '${t.khatamGoal}× khatam (${t.requiredJuz} juz)'
          '${t.endDate != null ? ' sampai ${_fmtDate(t.endDate!)}' : ' · ${fmtNum(t.amount, digits: 2)} juz/hari'}';
    case TargetType.date:
      return '${t.khatamGoal}× khatam, ${_fmtDate(t.startDate)} – ${t.endDate != null ? _fmtDate(t.endDate!) : 'bebas'}';
  }
}

class TargetScreen extends StatelessWidget {
  const TargetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = s.activeTarget;
    final th = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Target tilawah')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (t == null)
          const Text('Belum ada target aktif.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Chip(label: Text(t.status == 'paused' ? 'Dijeda' : 'Aktif')),
                  const Spacer(),
                  Text('Mulai ${_fmtDate(t.startDate)}', style: th.textTheme.bodySmall),
                ]),
                const SizedBox(height: 8),
                Text(t.type.label, style: th.textTheme.labelLarge),
                Text(describeTarget(t),
                    style: th.textTheme.titleLarge?.copyWith(
                        color: th.colorScheme.primary, fontWeight: FontWeight.w700)),
                if (t.purpose.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Tujuan: ${t.purpose}'),
                  ),
                if (t.type == TargetType.khatam || t.type == TargetType.date) ...[
                  const SizedBox(height: 12),
                  Builder(builder: (_) {
                    final (done, req) = TargetCalc.khatamProgress(t, s.result);
                    final perDay = TargetCalc.juzPerDayFor(t, s.result, s.today);
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      LinearProgressIndicator(value: req == 0 ? 0 : done / req, minHeight: 8),
                      const SizedBox(height: 6),
                      Text('${fmtNum(done, digits: 2)} dari $req juz '
                          '(${fmtNum(done / 30, digits: 2)} dari ${t.khatamGoal} khatam)'),
                      Text('Perkiraan kebutuhan: ${fmtNum(perDay, digits: 2)} juz/hari',
                          style: th.textTheme.bodySmall),
                    ]);
                  }),
                ],
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    icon: Icon(t.status == 'paused' ? Icons.play_arrow : Icons.pause),
                    label: Text(t.status == 'paused' ? 'Lanjutkan' : 'Jeda sementara'),
                    onPressed: () => s.setTargetPaused(t.status != 'paused'),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Ubah'),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TargetFormScreen(existing: t))),
                  ),
                ]),
              ]),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Buat target baru'),
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const TargetFormScreen())),
        ),
        const SizedBox(height: 8),
        Text(
          'Target bisa diubah kapan saja. Tidak ada hukuman bila target tidak tercapai, '
          'dan seluruh catatan bacaan tetap tersimpan.',
          style: th.textTheme.bodySmall,
        ),
        const SectionTitle('Riwayat target'),
        if (s.targetHistory.isEmpty) const Text('Belum ada riwayat target.'),
        for (final h in s.targetHistory)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                title: Text(describeTarget(h)),
                subtitle: Text(
                    '${_fmtDate(h.startDate)} – ${h.archivedAt != null ? _fmtDate(h.archivedAt!) : ''}'
                    '${h.purpose.isNotEmpty ? '\n${h.purpose}' : ''}'),
              ),
            ),
          ),
      ]),
    );
  }
}

class TargetFormScreen extends StatefulWidget {
  const TargetFormScreen({super.key, this.existing});
  final ReadingTarget? existing;

  @override
  State<TargetFormScreen> createState() => _TargetFormScreenState();
}

class _TargetFormScreenState extends State<TargetFormScreen> {
  TargetType _type = TargetType.juz;
  final _amount = TextEditingController(text: '1');
  final _goal = TextEditingController(text: '1');
  final _purpose = TextEditingController(text: 'Meningkatkan istiqamah');
  DateTime _start = DateTime.now();
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _type = e.type;
      _amount.text = fmtNum(e.amount, digits: 2).replaceAll(',', '.');
      _goal.text = e.khatamGoal.toString();
      _purpose.text = e.purpose;
      _start = parseDateKey(e.startDate);
      _end = e.endDate != null ? parseDateKey(e.endDate!) : null;
    }
  }

  double get _amountVal => double.tryParse(_amount.text.replaceAll(',', '.')) ?? 0;
  int get _goalVal => int.tryParse(_goal.text) ?? 0;

  List<num> get _presets => switch (_type) {
        TargetType.juz => [0.25, 0.5, 1, 2, 5],
        TargetType.pages => [1, 2, 5, 10, 20],
        TargetType.minutes => [5, 10, 15, 30, 60],
        TargetType.khatam => [0.5, 1, 2, 3],
        TargetType.date => const [],
      };

  String get _amountLabel => switch (_type) {
        TargetType.juz => 'Juz per hari',
        TargetType.pages => 'Halaman per hari',
        TargetType.minutes => 'Menit per hari',
        TargetType.khatam => 'Juz per hari (bila tanpa tanggal selesai)',
        TargetType.date => '',
      };

  bool get _needsGoal => _type == TargetType.khatam || _type == TargetType.date;

  String? _validate() {
    if (_type != TargetType.date && _amountVal <= 0 &&
        !(_type == TargetType.khatam && _end != null)) {
      return 'Isi jumlah lebih dari 0.';
    }
    if (_needsGoal && _goalVal <= 0) return 'Isi jumlah khatam minimal 1.';
    if (_type == TargetType.date && _end == null) return 'Pilih tanggal selesai.';
    if (_end != null && _end!.isBefore(_start)) {
      return 'Tanggal selesai harus setelah tanggal mulai.';
    }
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) {
      showSnack(context, err);
      return;
    }
    final s = context.read<AppState>();
    final e = widget.existing;
    if (e != null) {
      await s.updateTarget(e.copyWith(
        type: _type,
        amount: _amountVal,
        khatamGoal: _needsGoal ? _goalVal : e.khatamGoal,
        startDate: dateKey(_start),
        endDate: _end != null ? dateKey(_end!) : null,
        clearEndDate: _end == null,
        purpose: _purpose.text.trim(),
      ));
    } else {
      await s.createTarget(ReadingTarget(
        id: newId(),
        type: _type,
        amount: _amountVal,
        khatamGoal: _needsGoal ? _goalVal : 1,
        startDate: dateKey(_start),
        endDate: _end != null ? dateKey(_end!) : null,
        status: 'active',
        purpose: _purpose.text.trim(),
        createdAt: nowIso(),
        updatedAt: nowIso(),
      ));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    String preview = '';
    if (_needsGoal && _goalVal > 0) {
      preview = '$_goalVal× khatam = ${_goalVal * 30} juz.';
      if (_end != null && !_end!.isBefore(_start)) {
        final days = _end!.difference(_start).inDays + 1;
        preview += ' Dalam $days hari ≈ ${fmtNum(_goalVal * 30 / days, digits: 2)} juz/hari '
            '(≈ ${fmtNum(_goalVal * 30 / days * QuranMeta.pagesPerJuz)} halaman/hari).';
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Target baru' : 'Ubah target')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Jenis target', style: th.textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final tp in TargetType.values)
            ChoiceChip(
              label: Text(tp.label),
              selected: _type == tp,
              onSelected: (_) => setState(() {
                _type = tp;
                if (_presets.isNotEmpty && _amountVal <= 0) _amount.text = '1';
              }),
            ),
        ]),
        const SizedBox(height: 16),
        if (_type != TargetType.date) ...[
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: _amountLabel),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 6, children: [
            for (final p in _presets)
              ActionChip(
                label: Text(fmtNum(p.toDouble(), digits: 2)),
                onPressed: () => setState(() => _amount.text = p.toString()),
              ),
          ]),
          const SizedBox(height: 16),
        ],
        if (_needsGoal) ...[
          TextField(
            controller: _goal,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Jumlah khatam', helperText: 'Tidak ada batas maksimal'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 6, children: [
            for (final g in [1, 2, 3, 10, 36])
              ActionChip(
                label: Text('$g×'),
                onPressed: () => setState(() => _goal.text = '$g'),
              ),
          ]),
          const SizedBox(height: 16),
        ],
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.flag_outlined),
              label: Text('Mulai ${DateFormat('d MMM y', 'id_ID').format(_start)}'),
              onPressed: () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: _start,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100));
                if (d != null) setState(() => _start = d);
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.event_available),
              label: Text(_end == null
                  ? 'Selesai: bebas'
                  : 'Selesai ${DateFormat('d MMM y', 'id_ID').format(_end!)}'),
              onPressed: () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: _end ?? _start.add(const Duration(days: 30)),
                    firstDate: _start,
                    lastDate: DateTime(2100));
                if (d != null) setState(() => _end = d);
              },
            ),
          ),
          if (_end != null)
            IconButton(
                tooltip: 'Hapus tanggal selesai',
                onPressed: () => setState(() => _end = null),
                icon: const Icon(Icons.close)),
        ]),
        const SizedBox(height: 16),
        TextField(
          controller: _purpose,
          decoration: const InputDecoration(labelText: 'Tujuan (opsional)'),
        ),
        if (preview.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(preview))),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: _save, child: const Text('Simpan target')),
        const SizedBox(height: 8),
        if (widget.existing == null)
          Text('Target aktif sebelumnya akan disimpan di riwayat.',
              style: th.textTheme.bodySmall),
      ]),
    );
  }
}
