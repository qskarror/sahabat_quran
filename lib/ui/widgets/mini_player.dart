import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/quran_meta.dart';
import '../audio_controller.dart';

/// Pemutar mini yang tampil di semua layar selama murottal aktif.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.onOpen});
  final void Function(int surah, int ayah)? onOpen;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AyahAudioController>();
    if (!a.active && a.error == null) return const SizedBox.shrink();
    final t = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emerald, AppColors.emeraldDeep]),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: a.surah == null ? null : () => onOpen?.call(a.surah!, a.ayah ?? 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12)),
                    child: a.loading
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.gold))
                        : const Icon(Icons.graphic_eq, color: AppColors.gold),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.error ??
                                '${QuranMeta.surahNames[(a.surah ?? 1) - 1]} · Ayat ${a.ayah}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.textTheme.titleSmall?.copyWith(
                                color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${a.reciter.name}${a.repeatEach > 1 ? ' · ulang ${a.repeatEach}×' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.textTheme.labelSmall?.copyWith(color: Colors.white70),
                          ),
                        ]),
                  ),
                  _btn(Icons.skip_previous_rounded, a.previous, 'Sebelumnya'),
                  _btn(a.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      () => a.playing ? a.pause() : a.resume(), 'Putar/jeda',
                      big: true),
                  _btn(Icons.skip_next_rounded, a.next, 'Berikutnya'),
                  _btn(Icons.close_rounded, a.stop, 'Tutup'),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Ikon "next/previous" dibalik karena arah baca Al-Qur'an kanan → kiri.
  Widget _btn(IconData i, VoidCallback onTap, String label, {bool big = false}) =>
      Semantics(
        label: label,
        button: true,
        child: IconButton(
          onPressed: onTap,
          icon: Icon(i, color: Colors.white, size: big ? 32 : 24),
          visualDensity: VisualDensity.compact,
        ),
      );
}
