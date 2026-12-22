import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/services/recitation_evaluator.dart';
import 'package:murattel_qoraan_app/core/services/word_audio_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// تدريب على نطق كلمة داخل آية: اختيار الكلمة، عدد التكرار، الفاصل، السرعة.
class WordPracticeController extends GetxController {
  WordPracticeController({
    required this.surahId,
    required this.ayah,
    this.focusWord,
    this.positionHint,
  });

  /// كلمة تُحدَّد تلقائياً عند الفتح (من التسميع)، ورتبتها التقريبية في الآية.
  final String? focusWord;
  final int? positionHint;

  final int surahId;
  final int ayah;

  static const String _audioKey = 'word_practice';

  late final AppStorage _storage = Get.find<AppStorage>();
  late final WordAudioService _service = WordAudioService(_storage);
  AudioController get _audio => Get.find<AudioController>();

  final words = <QuranWord>[].obs;
  final selected = 0.obs;
  final isLoading = true.obs;
  final failed = false.obs;

  final repeat = 5.obs;
  final gapSeconds = 1.obs;
  final speed = 1.0.obs;

  static const List<double> speeds = [0.5, 0.75, 1.0];

  QuranWord? get current =>
      words.isEmpty ? null : words[selected.value.clamp(0, words.length - 1)];

  @override
  void onInit() {
    super.onInit();
    repeat.value = _storage.getInt('word_practice_repeat') ?? 5;
    gapSeconds.value = _storage.getInt('word_practice_gap') ?? 1;
    speed.value = _storage.getDouble('word_practice_speed') ?? 1.0;
    _load();
  }

  Future<void> _load() async {
    isLoading.value = true;
    failed.value = false;
    try {
      words.assignAll(await _service.words(surahId, ayah));
      selected.value = focusIndex(words, focusWord, positionHint);
      failed.value = words.isEmpty;
    } catch (e) {
      debugPrint('Word practice: فشل التحميل: $e');
      failed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> retry() => _load();

  /// فهرس الكلمة المطلوبة بالتطابق بعد إزالة التشكيل؛ وإن تكرر النص فالأقرب
  /// إلى الرتبة المتوقعة، وإن لم يوجد فالأولى.
  static int focusIndex(List<QuranWord> words, String? focus, int? hint) {
    if (focus == null || words.isEmpty) return 0;
    final target = RecitationEvaluator.normalize(focus);
    if (target.isEmpty) return 0;
    var best = -1;
    for (var i = 0; i < words.length; i++) {
      if (RecitationEvaluator.normalize(words[i].text) != target) continue;
      if (best == -1 ||
          (hint != null &&
              (i - (hint - 1)).abs() < (best - (hint - 1)).abs())) {
        best = i;
      }
    }
    return best == -1 ? 0 : best;
  }

  void select(int index) {
    selected.value = index;
    play();
  }

  void setRepeat(int v) {
    repeat.value = v.clamp(1, 20).toInt();
    _storage.setInt('word_practice_repeat', repeat.value);
  }

  void setGap(int v) {
    gapSeconds.value = v.clamp(0, 5).toInt();
    _storage.setInt('word_practice_gap', gapSeconds.value);
  }

  void setSpeed(double v) {
    speed.value = v;
    _storage.setDouble('word_practice_speed', v);
  }

  Future<void> play() async {
    final w = current;
    if (w == null) return;
    await _audio.playUrlLoop(
      selectionKey: _audioKey,
      title: w.text,
      url: w.audioUrl,
      times: repeat.value,
      gap: Duration(seconds: gapSeconds.value),
      speed: speed.value,
    );
  }

  Future<void> stop() async {
    if (_audio.playingSelectionKey.value == _audioKey) {
      await _audio.stopSelection();
    }
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
