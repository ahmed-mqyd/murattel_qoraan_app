import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/data/azkar_library_data.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/services/page_matcher.dart';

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
  final scanning = false.obs;

  static const MethodChannel _ocr = MethodChannel('murattel/ocr');
  PageMatcher? _matcher;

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

  Future<List<dynamic>> _quran() async => _surahs ??=
      jsonDecode(await rootBundle.loadString('assets/quran.json'))
          as List<dynamic>;

  /// يصوّر صفحة من المصحف الورقي ويتعرّف على رقمها **على الجهاز**. تُحذف
  /// الصورة بعد القراءة ولا تُرسل إلى أي خادم. يعيد null إن أُلغي التصوير.
  Future<({int page, String surah})?> scanPage() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 92,
    );
    if (photo == null) return null;
    scanning.value = true;
    try {
      final text = await _ocr.invokeMethod<String>('recognize', {
        'path': photo.path,
      });
      final surahs = await _quran();
      _matcher ??= PageMatcher(surahs);
      final match = _matcher!.match(text ?? '');
      if (match == null) {
        throw const FormatException('no page matched');
      }
      final first = ayahsInPageRange(surahs, match.page, match.page).first;
      return (
        page: match.page,
        surah: surahs[first.surahId - 1]['name'] as String,
      );
    } finally {
      scanning.value = false;
      try {
        await File(photo.path).delete();
      } catch (_) {}
    }
  }

  Future<List<AyahRef>> _ayahs() async {
    await _quran();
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
