import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/mushaf_data.dart';
import '../../data/quran_source.dart';
import '../audio_controller.dart';
import '../widgets/common.dart';
import 'doa_screen.dart';
import 'khatam_screen.dart';
import 'logs_screen.dart';
import 'notes_screen.dart';
import 'target_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    void go(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.emerald,
              child: Text(s.greetingName.characters.first.toUpperCase(),
                  style: const TextStyle(color: Colors.white)),
            ),
            title: Text(s.greetingName),
            subtitle: const Text('Data tersimpan di perangkat ini · tanpa akun'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(const DisplaySettingsScreen()),
          ),
        ),
        const SectionTitle('Ibadah'),
        _tile(Icons.flag_outlined, 'Target tilawah', () => go(const TargetScreen())),
        _tile(Icons.history, 'Riwayat & koreksi bacaan', () => go(const LogsScreen())),
        _tile(Icons.workspace_premium_outlined, 'Penghitung khatam', () => go(const KhatamScreen())),
        _tile(Icons.edit_note, 'Tadabbur & catatan', () => go(const NotesScreen())),
        _tile(Icons.volunteer_activism_outlined, 'Doa harian', () => go(const DoaScreen())),
        _tile(Icons.psychology_outlined, 'Hafalan & murajaah',
            null, subtitle: 'Tahap berikutnya'),
        const SectionTitle('Aplikasi'),
        _tile(Icons.notifications_outlined, 'Pengingat', () => go(const RemindersScreen())),
        _tile(Icons.palette_outlined, 'Tampilan & bacaan', () => go(const DisplaySettingsScreen())),
        _tile(Icons.download_for_offline_outlined, 'Mushaf offline', () => go(const OfflineScreen())),
        _tile(Icons.backup_outlined, 'Backup, pemulihan & ekspor', () => go(const BackupScreen())),
        _tile(Icons.info_outline, 'Tentang & sumber data', () => go(const AboutScreen())),
      ]),
    );
  }

  Widget _tile(IconData i, String t, VoidCallback? onTap, {String? subtitle}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Card(
          child: ListTile(
            leading: Icon(i),
            title: Text(t),
            subtitle: subtitle != null ? Text(subtitle) : null,
            enabled: onTap != null,
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
class DisplaySettingsScreen extends StatelessWidget {
  const DisplaySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Tampilan & bacaan')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextFormField(
          initialValue: st.displayName,
          decoration: const InputDecoration(labelText: 'Nama panggilan'),
          onChanged: (v) {
            st.displayName = v.trim();
            s.saveSettings();
          },
        ),
        const SizedBox(height: 16),
        const Text('Mode tampilan'),
        const SizedBox(height: 6),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Sistem')),
            ButtonSegment(value: 1, label: Text('Terang')),
            ButtonSegment(value: 2, label: Text('Malam')),
          ],
          selected: {st.darkMode == null ? 0 : (st.darkMode! ? 2 : 1)},
          onSelectionChanged: (v) {
            st.darkMode = v.first == 0 ? null : v.first == 2;
            s.saveSettings();
          },
        ),
        const SizedBox(height: 16),
        Text('Ukuran teks Arab: ${st.arabicSize.round()}'),
        Slider(
            min: 20,
            max: 48,
            value: st.arabicSize,
            onChanged: (v) {
              st.arabicSize = v;
              s.saveSettings();
            }),
        Text('Ukuran terjemahan: ${st.translationSize.round()}'),
        Slider(
            min: 12,
            max: 24,
            value: st.translationSize,
            onChanged: (v) {
              st.translationSize = v;
              s.saveSettings();
            }),
        DropdownButtonFormField<String>(
          value: st.reciter,
          decoration: const InputDecoration(labelText: 'Qari default'),
          items: [
            for (final r in Reciter.all) DropdownMenuItem(value: r.id, child: Text(r.name)),
          ],
          onChanged: (v) {
            if (v == null) return;
            st.reciter = v;
            context.read<AyahAudioController>().reciter = Reciter.byId(v);
            s.saveSettings();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Murottal berhenti di akhir surah'),
          subtitle: const Text('Jika mati, murottal otomatis lanjut ke surah berikutnya'),
          value: st.stopAtSurahEnd,
          onChanged: (v) {
            st.stopAtSurahEnd = v;
            context.read<AyahAudioController>().stopAtSurahEnd = v;
            s.saveSettings();
          },
        ),
        const SizedBox(height: 16),
        Text('Koreksi tanggal Hijriah: ${st.hijriAdjust >= 0 ? '+' : ''}${st.hijriAdjust} hari'),
        Slider(
          min: -2,
          max: 2,
          divisions: 4,
          value: st.hijriAdjust.toDouble(),
          onChanged: (v) {
            st.hijriAdjust = v.round();
            s.saveSettings();
          },
        ),
        const Text(
          'Tanggal Hijriah dihitung dengan kalender tabular dan bisa berbeda ±1 hari '
          'dari ketetapan resmi. Sesuaikan bila perlu.',
          style: TextStyle(fontSize: 12),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.settings.reminders;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengingat')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final r = Reminder(DateTime.now().millisecondsSinceEpoch.toString(),
              'Jam khusus', 20, 0, true, 'Waktunya membaca Al-Qur\'an.');
          list.add(r);
          await s.saveSettings();
          if (context.mounted) _edit(context, s, r);
        },
        child: const Icon(Icons.add),
      ),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Wrap(spacing: 6, children: [
          for (final p in [
            ('Setelah Subuh', 5, 15),
            ('Setelah Zuhur', 12, 30),
            ('Setelah Asar', 15, 45),
            ('Setelah Magrib', 18, 30),
            ('Setelah Isya', 19, 45),
          ])
            ActionChip(
              label: Text('+ ${p.$1}'),
              onPressed: () {
                list.add(Reminder(DateTime.now().microsecondsSinceEpoch.toString(),
                    p.$1, p.$2, p.$3, true, 'Yuk, sapa Al-Qur\'an walau sedikit.'));
                s.saveSettings();
              },
            ),
        ]),
        const SizedBox(height: 8),
        for (final r in list)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: SwitchListTile(
              title: Text(
                  '${r.label} · ${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}'),
              subtitle: Text(r.message),
              value: r.enabled,
              onChanged: (v) {
                r.enabled = v;
                s.saveSettings();
              },
              secondary: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context, s, r)),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Jam salat berbeda di setiap daerah; sesuaikan jam pengingat dengan jadwal salat setempat. '
          'Pada versi MVP ini pengingat tampil di beranda; notifikasi sistem (FCM/lokal) '
          'dan jadwal salat otomatis berdasarkan lokasi menyusul di Tahap 3.',
          style: TextStyle(fontSize: 12),
        ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, AppState s, Reminder r) async {
    final label = TextEditingController(text: r.label);
    final msg = TextEditingController(text: r.message);
    var time = TimeOfDay(hour: r.hour, minute: r.minute);
    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Ubah pengingat'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: label, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.schedule),
              label: Text(time.format(c)),
              onPressed: () async {
                final t = await showTimePicker(context: c, initialTime: time);
                if (t != null) set(() => time = t);
              },
            ),
            const SizedBox(height: 8),
            TextField(controller: msg, decoration: const InputDecoration(labelText: 'Pesan')),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                s.settings.reminders.remove(r);
                s.saveSettings();
                Navigator.pop(c);
              },
              child: const Text('Hapus'),
            ),
            FilledButton(
              onPressed: () {
                r.label = label.text.trim();
                r.message = msg.text.trim();
                r.hour = time.hour;
                r.minute = time.minute;
                s.saveSettings();
                Navigator.pop(c);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  int? _progress;
  Set<int> _cached = {};
  bool _bundled = false;
  int _fonts = 0;
  int? _fontProgress;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = context.read<AppState>();
    final b = await s.quran.hasBundledTanzil();
    final c = await s.db.cachedSurahs();
    final f = await s.db.cachedFontCount();
    if (mounted) {
      setState(() {
        _bundled = b;
        _cached = c;
        _fonts = f;
      });
    }
  }

  Future<void> _downloadPages() async {
    final db = context.read<AppState>().db;
    var failed = 0;
    for (var p = 1; p <= MushafData.totalPages; p++) {
      if (!mounted) return;
      setState(() => _fontProgress = p);
      try {
        await MushafData.ensureFont(db, p);
      } catch (_) {
        failed++;
      }
    }
    await _refresh();
    if (mounted) {
      setState(() => _fontProgress = null);
      if (failed > 0) showSnack(context, '$failed halaman gagal diunduh. Coba lagi nanti.');
    }
  }

  Future<void> _download() async {
    final s = context.read<AppState>();
    await for (final n in s.quran.downloadAll()) {
      if (!mounted) return;
      setState(() => _progress = n);
    }
    await _refresh();
    if (mounted) setState(() => _progress = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mushaf offline')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Mushaf per halaman', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text('$_fonts dari 604 halaman tersimpan. Halaman yang pernah dibuka otomatis tersimpan.'),
        const SizedBox(height: 10),
        if (_fontProgress != null) ...[
          LinearProgressIndicator(value: _fontProgress! / 604),
          const SizedBox(height: 6),
          Text('Mengunduh halaman $_fontProgress/604…'),
        ] else
          FilledButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text('Unduh semua halaman (±90 MB)'),
            onPressed: _downloadPages,
          ),
        const Divider(height: 32),
        Text('Mode terjemahan', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        if (_bundled)
          const Text('Teks Tanzil sudah dibundel di aplikasi: seluruh mushaf tersedia offline.')
        else ...[
          Text('${_cached.length} dari 114 surah tersimpan untuk dibaca offline.'),
          const SizedBox(height: 12),
          if (_progress != null) ...[
            LinearProgressIndicator(value: _progress! / 114),
            const SizedBox(height: 6),
            Text('Mengunduh surah $_progress/114…'),
          ] else
            FilledButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Unduh seluruh mushaf (teks & terjemahan)'),
              onPressed: _download,
            ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Audio murottal diputar secara streaming. Unduhan audio offline akan disediakan '
          'setelah lisensi penyedia audio dikonfirmasi.',
          style: TextStyle(fontSize: 12),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  Future<void> _copy(BuildContext context, String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      showSnack(context, '$what disalin. Tempel ke catatan, email, atau berkas untuk disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & ekspor')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text(
          'Semua data hanya tersimpan di perangkat ini. Lakukan backup secara berkala '
          '(misalnya simpan ke catatan, email, atau Google Drive) agar data tidak hilang '
          'jika aplikasi dihapus atau ganti HP.',
        ),
        const SectionTitle('Backup manual'),
        FilledButton.icon(
          icon: const Icon(Icons.copy_all),
          label: const Text('Salin berkas backup (JSON)'),
          onPressed: () => _copy(context, s.exportBackupJson(), 'Backup'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.restore),
          label: const Text('Pulihkan dari backup'),
          onPressed: () => _restore(context, s),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pemulihan menggabungkan data berdasarkan ID unik, sehingga aman diulang dan '
          'tidak menggandakan catatan. Cocok untuk pindah perangkat.',
          style: TextStyle(fontSize: 12),
        ),
        const SectionTitle('Ekspor'),
        OutlinedButton.icon(
          icon: const Icon(Icons.table_chart_outlined),
          label: const Text('Riwayat bacaan (CSV)'),
          onPressed: () => _copy(context, s.exportLogsCsv(), 'Riwayat bacaan'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.notes),
          label: const Text('Catatan tadabbur (teks)'),
          onPressed: () => _copy(context, s.exportNotesText(), 'Catatan tadabbur'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.insights),
          label: const Text('Statistik harian (CSV)'),
          onPressed: () => _copy(context, s.exportStatsCsv(), 'Statistik'),
        ),
      ]),
    );
  }

  Future<void> _restore(BuildContext context, AppState s) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Tempel isi backup'),
        content: SizedBox(
          width: 500,
          child: TextField(controller: c, maxLines: 10, decoration: const InputDecoration(hintText: '{ "app": "sahabat_khatam", ... }')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final n = await s.restoreBackupJson(c.text);
      if (context.mounted) showSnack(context, 'Pemulihan selesai: $n data diperbarui.');
    } catch (e) {
      if (context.mounted) showSnack(context, 'Backup tidak valid: $e');
    }
  }
}

// ---------------------------------------------------------------------------
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang')),
      body: ListView(padding: const EdgeInsets.all(16), children: const [
        Text('SAHABAT KHATAM',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.emerald)),
        Text('Teman Istiqamah Bersama Al-Qur\'an'),
        SizedBox(height: 16),
        Text(
            'Menjadi aplikasi yang membantu umat Islam semakin dekat dengan Al-Qur\'an melalui '
            'kebiasaan membaca, memahami, menghafal, dan mengamalkannya.'),
        SizedBox(height: 16),
        Text('Sumber data', style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 6),
        Text('• Teks Al-Qur\'an: Tanzil Quran Text (tanzil.net) bila dibundel, '
            'atau teks Kemenag RI melalui API equran.id.\n'
            '• Terjemahan: Kementerian Agama RI.\n'
            '• Metadata juz & jumlah ayat: Tanzil (6.236 ayat).\n'
            '• Audio murottal: everyayah.com.\n'
            'Tidak ada teks ayat atau terjemahan yang dibuat oleh AI. Setiap surah yang dimuat '
            'diverifikasi jumlah dan urutan ayatnya; data yang tidak cocok ditolak.'),
        SizedBox(height: 16),
        Text('Privasi', style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 6),
        Text('Tanpa iklan, tanpa akun, tanpa server. Seluruh catatan ibadah hanya tersimpan di perangkat Anda.'),
      ]),
    );
  }
}
