import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/quran_meta.dart';
import '../data/quran_source.dart';

/// Pemutar murottal per ayat / per surah (berurutan) dengan pengulangan ayat.
class AyahAudioController extends ChangeNotifier {
  AyahAudioController(this.reciter) {
    _sub = _player.playerStateStream.listen(_onState);
  }

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _sub;
  Reciter reciter;

  int? surah;
  int? ayah;
  int repeatEach = 1; // ulang setiap ayat N kali
  int _played = 0;
  bool continuous = false; // lanjut ke ayat berikutnya (putar surah)
  bool loading = false;
  String? error;

  bool get playing => _player.playing;

  Future<void> play(int s, int a, {bool continuous = false, int? repeat}) async {
    surah = s;
    ayah = a;
    this.continuous = continuous;
    if (repeat != null) repeatEach = repeat;
    _played = 0;
    error = null;
    loading = true;
    notifyListeners();
    try {
      await _player.setUrl(reciter.ayahUrl(s, a));
      loading = false;
      notifyListeners();
      await _player.play();
    } catch (e) {
      loading = false;
      error = 'Audio tidak dapat diputar (periksa koneksi internet).';
      notifyListeners();
    }
  }

  Future<void> _onState(PlayerState st) async {
    if (st.processingState != ProcessingState.completed) {
      notifyListeners();
      return;
    }
    _played++;
    if (_played < repeatEach) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    final s = surah, a = ayah;
    if (continuous && s != null && a != null && a < QuranMeta.ayahCounts[s - 1]) {
      await play(s, a + 1, continuous: true);
    } else {
      await _player.stop();
      notifyListeners();
    }
  }

  Future<void> pause() async {
    await _player.pause();
    notifyListeners();
  }

  Future<void> resume() async {
    await _player.play();
    notifyListeners();
  }

  Future<void> stop() async {
    continuous = false;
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
