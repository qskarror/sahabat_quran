import 'package:flutter/material.dart';

import '../../data/quran_meta.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.hint});
  final String label;
  final String value;
  final IconData? icon;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) Icon(icon, size: 18, color: t.colorScheme.secondary),
            if (icon != null) const SizedBox(width: 6),
            Expanded(
                child: Text(label,
                    style: t.textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 6),
          Text(value,
              style: t.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700, color: t.colorScheme.primary)),
          if (hint != null)
            Text(hint!, style: t.textTheme.labelSmall?.copyWith(color: t.hintColor)),
        ]),
      ),
    );
  }
}

/// Grid statistik responsif.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 700 ? 4 : (c.maxWidth > 420 ? 3 : 2);
      final w = (c.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final ch in children) SizedBox(width: w, child: ch),
      ]);
    });
  }
}

/// Pemilih surah + ayat dengan validasi terhadap metadata.
class SurahAyahPicker extends StatelessWidget {
  const SurahAyahPicker({
    super.key,
    required this.label,
    required this.surah,
    required this.ayah,
    required this.onChanged,
  });
  final String label;
  final int surah;
  final int ayah;
  final void Function(int surah, int ayah) onChanged;

  @override
  Widget build(BuildContext context) {
    final max = QuranMeta.ayahCounts[surah - 1];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          flex: 3,
          child: DropdownButtonFormField<int>(
            key: ValueKey('surah-$label-$surah'),
            value: surah,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Surah'),
            items: [
              for (var s = 1; s <= 114; s++)
                DropdownMenuItem(
                    value: s, child: Text('$s. ${QuranMeta.surahNames[s - 1]}')),
            ],
            onChanged: (s) {
              if (s == null) return;
              final a = ayah.clamp(1, QuranMeta.ayahCounts[s - 1]);
              onChanged(s, a);
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: DropdownButtonFormField<int>(
            key: ValueKey('ayah-$label-$surah-$ayah'),
            value: ayah.clamp(1, max),
            isExpanded: true,
            decoration: InputDecoration(labelText: 'Ayat (1–$max)'),
            items: [
              for (var a = 1; a <= max; a++)
                DropdownMenuItem(value: a, child: Text('$a')),
            ],
            onChanged: (a) {
              if (a != null) onChanged(surah, a);
            },
          ),
        ),
      ]),
      const SizedBox(height: 4),
      Text('Juz ${QuranMeta.juzOf(surah, ayah.clamp(1, max))}',
          style: Theme.of(context).textTheme.labelSmall),
    ]);
  }
}

/// Grafik batang sederhana tanpa dependensi tambahan.
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.compare,
    this.height = 160,
    this.unit = '',
  });
  final List<double> values;
  final List<String> labels;
  final List<double>? compare; // mis. target
  final double height;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    var maxV = 0.0;
    for (final v in [...values, ...?compare]) {
      if (v > maxV) maxV = v;
    }
    if (maxV <= 0) maxV = 1;
    return SizedBox(
      height: height + 34,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Tooltip(
              message:
                  '${labels[i]}: ${values[i].toStringAsFixed(2)} $unit${compare != null ? ' / target ${compare![i].toStringAsFixed(2)}' : ''}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  SizedBox(
                    height: height,
                    child: Stack(alignment: Alignment.bottomCenter, children: [
                      if (compare != null)
                        Container(
                          height: height * (compare![i] / maxV),
                          decoration: BoxDecoration(
                            border: Border(
                                top: BorderSide(
                                    color: t.colorScheme.secondary, width: 2)),
                            color: t.colorScheme.secondary.withValues(alpha: 0.12),
                          ),
                        ),
                      FractionallySizedBox(
                        widthFactor: compare != null ? 0.6 : 1,
                        child: Container(
                          height: height * (values[i] / maxV),
                          decoration: BoxDecoration(
                            color: t.colorScheme.primary,
                            borderRadius:
                                const BorderRadius.vertical(top: Radius.circular(3)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 30,
                    child: Text(labels[i],
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: t.textTheme.labelSmall?.copyWith(fontSize: 9)),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

void showSnack(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
