import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/data/azkar_library_data.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';

/// تلاوة صفحة أو عدة صفحات من المصحف بالقارئ المختار.
class PageRecitationController extends GetxController {
  static const String _audioKey = 'page_recitation';

  AudioController get _audio => Get.find<AudioController>();

  final fromPage = 1.obs;
  final toPage = 1.obs;
  final speed = 1.0.obs;
  final gapSeconds = 0.obs;
  final isLoading = false.obs;
  final failed = false.obs;

  List<dynamic>? _surahs;

  bool get isPlayingThis =>
      _audio.playingSelectionKey.value == _audioKey && _audio.isPlaying.value;

  void setFrom(int page) {
    fromPage.value = page.clamp(1, kMushafPageCount);
    if (toPage.value < fromPage.value) toPage.value = fromPage.value;
  }

  void setTo(int page) {
    toPage.value = page.clamp(1, kMushafPageCount);
    if (fromPage.value > toPage.value) fromPage.value = toPage.value;
  }

  Future<List<AyahRef>> _ayahs() async {
    _surahs ??=
        jsonDecode(await rootBundle.loadString('assets/quran.json'))
            as List<dynamic>;
    return ayahsInPageRange(_surahs!, fromPage.value, toPage.value);
  }

  Future<void> play() async {
    isLoading.value = true;
    failed.value = false;
    try {
      final refs = await _ayahs();
      if (refs.isEmpty) {
        failed.value = true;
        return;
      }
      final label = fromPage.value == toPage.value
          ? 'صفحة ${fromPage.value}'
          : 'الصفحات ${fromPage.value}–${toPage.value}';
      await _audio.playAyahSelection(
        selectionKey: _audioKey,
        albumTitle: 'تلاوة المصحف — $label',
        ayahs: refs,
        gap: Duration(seconds: gapSeconds.value),
      );
      await _audio.audioPlayer.setSpeed(speed.value);
    } catch (e) {
      debugPrint('PageRecitation: فشل التشغيل: $e');
      failed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> togglePlayPause() async {
    if (_audio.playingSelectionKey.value != _audioKey) {
      await play();
    } else if (_audio.isPlaying.value) {
      await _audio.audioPlayer.pause();
    } else {
      await _audio.audioPlayer.play();
    }
  }

  Future<void> seekPrevious() => _audio.audioPlayer.seekToPrevious();
  Future<void> seekNext() => _audio.audioPlayer.seekToNext();

  Future<void> setSpeed(double v) async {
    speed.value = v;
    if (_audio.playingSelectionKey.value == _audioKey) {
      await _audio.audioPlayer.setSpeed(v);
    }
  }

  @override
  void onClose() {
    if (_audio.playingSelectionKey.value == _audioKey) {
      _audio.audioPlayer.stop();
    }
    super.onClose();
  }
}
