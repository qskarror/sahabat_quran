import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

class KhatamScreen extends StatelessWidget {
  const KhatamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final r = s.result;
    final cyc = r.current;
    final prog = cyc.juzProgress();
    final th = Theme.of(context);
    String fd(String k) => DateFormat('d MMM y', 'id_ID').format(parseDateKey(k));

    return Scaffold(
      appBar: AppBar(title: const Text('Penghitung khatam')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        OrnamentHeader(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Khatam ke-${cyc.number}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              '${cyc.coveredCount} dari ${QuranMeta.totalAyat} ayat · ${fmtNum(cyc.coveredJuz, digits: 2)} dari 30 juz',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: cyc.percent,
              minHeight: 10,
              color: AppColors.gold,
              backgroundColor: Colors.white24,
            ),
            const SizedBox(height: 6),
            Text('Dimulai ${fd(cyc.startDate)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        const SectionTitle('Progres per juz'),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 600 ? 10 : 5;
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (var j = 1; j <= 30; j++)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    final st = QuranMeta.juzStart(j);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ReaderScreen(surah: st.$1, initialAyah: st.$2)));
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Color.lerp(
                          th.colorScheme.primary.withValues(alpha: 0.08),
                          th.colorScheme.primary,
                          prog[j - 1]),
                    ),
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('$j',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: prog[j - 1] > 0.5 ? Colors.white : null)),
                        Text('${(prog[j - 1] * 100).round()}%',
                            style: TextStyle(
                                fontSize: 10,
                                color: prog[j - 1] > 0.5 ? Colors.white70 : null)),
                      ]),
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 8),
        Text(
          'Khatam dihitung setelah seluruh 30 juz (6.236 ayat) tercatat. '
          'Ayat yang dibaca ulang dalam putaran yang sama tidak menambah progres.',
          style: th.textTheme.bodySmall,
        ),
        SectionTitle('Riwayat khatam (${r.completedCount})'),
        if (r.completed.isEmpty) const Text('Belum ada khatam yang selesai. Teruslah membaca, sedikit demi sedikit.'),
        for (final c in r.completed.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.workspace_premium, color: AppColors.gold),
                title: Text('Khatam ke-${c.number}'),
                subtitle: Text(
                    '${fd(c.startDate)} – ${fd(c.endDate!)} · ${TargetDays.between(c.startDate, c.endDate!) + 1} hari'),
              ),
            ),
          ),
      ]),
    );
  }
}

class TargetDays {
  static int between(String a, String b) =>
      parseDateKey(b).difference(parseDateKey(a)).inDays;
}
