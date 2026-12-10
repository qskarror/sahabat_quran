import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _q = '';
  String? _cat;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _q.toLowerCase();
    final notes = s.activeNotes.where((n) {
      if (_cat != null && n.category != _cat) return false;
      if (q.isEmpty) return true;
      final ref = n.surah != null ? QuranMeta.surahNames[n.surah! - 1].toLowerCase() : '';
      return n.title.toLowerCase().contains(q) ||
          n.body.toLowerCase().contains(q) ||
          ref.contains(q);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Tadabbur & catatan')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const NoteFormScreen())),
        child: const Icon(Icons.add),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search), hintText: 'Cari catatan'),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: _cat == null,
                    onSelected: (_) => setState(() => _cat = null)),
              ),
              for (final e in TadabburNote.categories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                      label: Text(e.value),
                      selected: _cat == e.key,
                      onSelected: (_) => setState(() => _cat = e.key)),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(Icons.lock_outline, size: 14),
            SizedBox(width: 4),
            Text('Semua catatan bersifat privat.', style: TextStyle(fontSize: 12)),
          ]),
        ),
        Expanded(
          child: notes.isEmpty
              ? const Center(child: Text('Belum ada catatan.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                  itemCount: notes.length,
                  itemBuilder: (context, i) {
                    final n = notes[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(n.title.isEmpty ? '(tanpa judul)' : n.title),
                        subtitle: Text(
                          '${TadabburNote.categories[n.category] ?? n.category}'
                          '${n.surah != null ? ' · QS ${QuranMeta.surahNames[n.surah! - 1]}${n.ayah != null ? ': ${n.ayah}' : ''}' : ''}'
                          '\n${n.body}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => NoteFormScreen(existing: n))),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

class NoteFormScreen extends StatefulWidget {
  const NoteFormScreen({super.key, this.existing, this.surah, this.ayah});
  final TadabburNote? existing;
  final int? surah;
  final int? ayah;

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _cat = 'refleksi';
  int? _surah, _ayah;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _body.text = e.body;
      _cat = e.category;
      _surah = e.surah;
      _ayah = e.ayah;
    } else {
      _surah = widget.surah;
      _ayah = widget.ayah;
      if (_surah != null) _cat = 'kesan';
    }
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    final e = widget.existing;
    final n = e == null
        ? TadabburNote(
            id: newId(),
            surah: _surah,
            ayah: _ayah,
            category: _cat,
            title: _title.text.trim(),
            body: _body.text.trim(),
            createdAt: nowIso(),
            updatedAt: nowIso())
        : TadabburNote(
            id: e.id,
            surah: _surah,
            ayah: _ayah,
            category: _cat,
            title: _title.text.trim(),
            body: _body.text.trim(),
            createdAt: e.createdAt,
            updatedAt: nowIso());
    await s.saveNote(n);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await context.read<AppState>().saveNote(widget.existing!.copyWith(deleted: true));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Catatan baru' : 'Ubah catatan'),
        actions: [
          if (widget.existing != null)
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in TadabburNote.categories.entries)
            ChoiceChip(
              label: Text(e.value),
              selected: _cat == e.key,
              onSelected: (_) => setState(() => _cat = e.key),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<int?>(
              value: _surah,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Surah (opsional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('—')),
                for (var i = 1; i <= 114; i++)
                  DropdownMenuItem<int?>(
                      value: i, child: Text('$i. ${QuranMeta.surahNames[i - 1]}')),
              ],
              onChanged: (v) => setState(() {
                _surah = v;
                _ayah = v == null ? null : 1;
              }),
            ),
          ),
          const SizedBox(width: 8),
          if (_surah != null)
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                key: ValueKey('note-ayah-$_surah'),
                value: _ayah ?? 1,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Ayat'),
                items: [
                  for (var a = 1; a <= QuranMeta.ayahCounts[_surah! - 1]; a++)
                    DropdownMenuItem(value: a, child: Text('$a')),
                ],
                onChanged: (v) => setState(() => _ayah = v),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Judul')),
        const SizedBox(height: 12),
        TextField(
          controller: _body,
          minLines: 6,
          maxLines: 16,
          decoration: const InputDecoration(
              labelText: 'Isi catatan', alignLabelWithHint: true),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ]),
    );
  }
}
