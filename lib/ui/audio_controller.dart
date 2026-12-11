import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data/quran_meta.dart';
import '../data/quran_source.dart';

/// Pemutar murottal GLOBAL (satu untuk seluruh aplikasi).
/// - Otomatis lanjut ke ayat berikutnya, dan ke surah berikutnya.
/// - Tetap berbunyi saat pindah layar, berganti halaman, atau aplikasi di
///   latar belakang (just_audio_background + notifikasi kontrol media).
/// - Ulangi tiap ayat N kali (untuk hafalan/murajaah).
class AyahAudioController extends ChangeNotifier {
  AyahAudioController(this.reciter) {
    _sub = _player.playerStateStream.listen(_onState);
  }

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _sub;
  Reciter reciter;

  int? surah;
  int? ayah;
  int repeatEach = 1;
  int _played = 0;

  /// Berhenti otomatis di akhir surah (false = lanjut ke surah berikutnya).
  bool stopAtSurahEnd = false;
  bool loading = false;
  String? error;
  bool _advancing = false;

  bool get active => surah != null;
  bool get playing => _player.playing;

  Future<void> play(int s, int a, {int? repeat}) async {
    surah = s;
    ayah = a;
    if (repeat != null) repeatEach = repeat;
    _played = 0;
    error = null;
    loading = true;
    notifyListeners();
    try {
      await _player.setAudioSource(AudioSource.uri(
        Uri.parse(reciter.ayahUrl(s, a)),
        tag: MediaItem(
          id: '$s:$a',
          album: 'Sahabat Khatam',
          title: 'QS ${QuranMeta.surahNames[s - 1]} : $a',
          artist: reciter.name,
        ),
      ));
      loading = false;
      notifyListeners();
      await _player.play();
    } catch (e) {
      loading = false;
      error = 'Audio tidak dapat diputar. Periksa koneksi internet.';
      notifyListeners();
    }
  }

  Future<void> _onState(PlayerState st) async {
    if (st.processingState != ProcessingState.completed) {
      notifyListeners();
      return;
    }
    if (_advancing) return;
    _advancing = true;
    try {
      _played++;
      if (_played < repeatEach) {
        await _player.seek(Duration.zero);
        await _player.play();
        return;
      }
      final next = _next();
      if (next == null) {
        await _player.stop();
        notifyListeners();
      } else {
        await play(next.$1, next.$2);
      }
    } finally {
      _advancing = false;
    }
  }

  (int, int)? _next() {
    final s = surah, a = ayah;
    if (s == null || a == null) return null;
    if (a < QuranMeta.ayahCounts[s - 1]) return (s, a + 1);
    if (stopAtSurahEnd || s == 114) return null;
    return (s + 1, 1);
  }

  Future<void> next() async {
    final n = _next();
    if (n != null) await play(n.$1, n.$2);
  }

  Future<void> previous() async {
    final s = surah, a = ayah;
    if (s == null || a == null) return;
    if (a > 1) {
      await play(s, a - 1);
    } else if (s > 1) {
      await play(s - 1, QuranMeta.ayahCounts[s - 2]);
    }
  }

  Future<void> pause() async {
    await _player.pause();
    notifyListeners();
  }

  Future<void> resume() async {
    if (_player.processingState == ProcessingState.completed ||
        _player.processingState == ProcessingState.idle) {
      if (surah != null) await play(surah!, ayah ?? 1);
      return;
    }
    await _player.play();
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    surah = null;
    ayah = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    _player.dispose();
    super.dispose();
  }
}
