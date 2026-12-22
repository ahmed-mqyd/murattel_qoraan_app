import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/data/azkar_library_data.dart';
import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/hifz_review_service.dart';
import 'package:murattel_qoraan_app/core/services/quran_text_service.dart';
import 'package:murattel_qoraan_app/core/services/spaced_repetition.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/screens/hifz_practice_screen/controller/hifz_practice_controller.dart';

/// كلمة (أو علامة آية) في نص المقطع المعروض في جلسة المراجعة.
class ReviewToken {
  const ReviewToken(this.text, {required this.ayah, this.isMarker = false});
  final String text;
  final int ayah;
  final bool isMarker;
}

class HifzReviewController extends GetxController {
  static const String _audioKey = 'hifz_review';

  /// أقصى عدد مقاطع صوتية في قائمة التشغيل الواحدة.
  static const int _maxPlaylistItems = 400;

  /// نسب الإخفاء لكل مستوى (٠٪ إلى ١٠٠٪).
  static const List<double> hideRatios = [0, 0.25, 0.5, 0.75, 1];

  late final AppStorage _storage = Get.find<AppStorage>();
  late final HifzReviewService _service = HifzReviewService(_storage);
  late final QuranTextService _text = QuranTextService(_storage);
  AudioController get _audio => Get.find<AudioController>();

  final items = <HifzReviewItem>[].obs;

  // ───────────── نموذج إضافة مقطع ─────────────
  final formSurahId = 1.obs;
  final formStart = 1.obs;
  final formEnd = 7.obs;

  // ───────────── الجلسة ─────────────
  final Rxn<HifzReviewItem> active = Rxn<HifzReviewItem>();
  final tokens = <ReviewToken>[].obs;
  final hideLevel = 1.obs;
  final revealed = <int>{}.obs;
  final isLoadingText = false.obs;
  final loadFailed = false.obs;

  /// تكرار كل آية (يحدده المستخدم) وتكرار المقطع كاملاً عند الاستماع.
  final repeatEach = 3.obs;
  final repeatPassage = 1.obs;

  /// سرعة التشغيل (٠٫٧٥ – ١٫٢٥) والفاصل الصامت بين المقاطع بالثواني.
  final speed = 1.0.obs;
  final gapSeconds = 2.obs;

  List<int> _hideOrder = [];

  @override
  void onInit() {
    super.onInit();
    items.assignAll(_service.load());
    repeatEach.value = _storage.getInt('hifz_review_repeat_each') ?? 3;
    repeatPassage.value = _storage.getInt('hifz_review_repeat_passage') ?? 1;
    speed.value = _storage.getDouble('hifz_review_speed') ?? 1.0;
    gapSeconds.value = _storage.getInt('hifz_review_gap') ?? 2;
  }

  @override
  void onClose() {
    stopAudio();
    super.onClose();
  }

  // ───────────── القائمة ─────────────

  List<HifzReviewItem> get dueItems {
    final today = DateTime.now();
    final due = items.where((i) => SpacedRepetition.isDue(i, today)).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return due;
  }

  String surahLabel(HifzReviewItem item) =>
      'سورة ${SurahMetas.byId(item.surahId).arabicName}';

  /// وصف موعد المراجعة القادمة بالعربية.
  String dueLabel(HifzReviewItem item) {
    final today = SpacedRepetition.dateOnly(DateTime.now());
    final days = item.dueDate.difference(today).inDays;
    if (days <= 0) return 'مستحق اليوم';
    if (days == 1) return 'غداً';
    return 'بعد $days يوماً';
  }

  // ───────────── إضافة وحذف ─────────────

  void setFormSurah(int id) {
    formSurahId.value = id;
    final count = SurahMetas.byId(id).verseCount;
    formStart.value = 1;
    formEnd.value = math.min(count, 7);
  }

  void setFormStart(int v) {
    final count = SurahMetas.byId(formSurahId.value).verseCount;
    formStart.value = v.clamp(1, count).toInt();
    if (formEnd.value < formStart.value) formEnd.value = formStart.value;
  }

  void setFormEnd(int v) {
    final count = SurahMetas.byId(formSurahId.value).verseCount;
    formEnd.value = v.clamp(formStart.value, count).toInt();
  }

  Future<bool> addPassage() async {
    final item = HifzReviewItem(
      surahId: formSurahId.value,
      startAyah: formStart.value,
      endAyah: formEnd.value,
      dueDate: SpacedRepetition.dateOnly(DateTime.now()),
    );
    if (items.any((i) => i.id == item.id)) {
      Get.snackbar('مرتل القرآن', 'هذا المقطع مضاف مسبقاً للمراجعة.');
      return false;
    }
    items.add(item);
    await _service.save(items);
    return true;
  }

  Future<void> removeItem(HifzReviewItem item) async {
    items.removeWhere((i) => i.id == item.id);
    await _service.save(items);
  }

  // ───────────── الجلسة ─────────────

  Future<void> startSession(HifzReviewItem item) async {
    active.value = item;
    tokens.clear();
    revealed.clear();
    hideLevel.value = 1;
    loadFailed.value = false;
    isLoadingText.value = true;
    try {
      final ayahs = await _text.surahAyahs(item.surahId);
      final end = math.min(item.endAyah, ayahs.length);
      final built = <ReviewToken>[];
      for (var n = item.startAyah; n <= end; n++) {
        for (final w in ayahs[n - 1].split(RegExp(r'\s+'))) {
          if (w.trim().isNotEmpty) built.add(ReviewToken(w, ayah: n));
        }
        built.add(
          ReviewToken('﴿${_arabicDigits(n)}﴾', ayah: n, isMarker: true),
        );
      }
      tokens.assignAll(built);
      _shuffleHideOrder(item);
    } catch (e) {
      debugPrint('Hifz review: فشل تحميل النص: $e');
      loadFailed.value = true;
    } finally {
      isLoadingText.value = false;
    }
  }

  /// ترتيب إخفاء ثابت للجلسة: رفع المستوى يخفي المزيد دون تغيير ما أُخفي قبله.
  void _shuffleHideOrder(HifzReviewItem item) {
    final hideable = <int>[
      for (var i = 0; i < tokens.length; i++)
        if (!tokens[i].isMarker) i,
    ];
    hideable.shuffle(math.Random(item.id.hashCode ^ item.repetitions));
    _hideOrder = hideable;
  }

  void setHideLevel(int level) {
    hideLevel.value = level.clamp(0, hideRatios.length - 1).toInt();
    revealed.clear();
  }

  bool isHidden(int tokenIndex) {
    if (tokens[tokenIndex].isMarker || revealed.contains(tokenIndex)) {
      return false;
    }
    final count = (_hideOrder.length * hideRatios[hideLevel.value]).round();
    return _hideOrder.take(count).contains(tokenIndex);
  }

  void reveal(int tokenIndex) => revealed.add(tokenIndex);

  void revealAll() {
    for (var i = 0; i < tokens.length; i++) {
      revealed.add(i);
    }
  }

  Future<void> rate(ReviewRating rating) async {
    final item = active.value;
    if (item == null) return;
    await stopAudio();

    final updated = SpacedRepetition.review(item, rating, DateTime.now());
    final index = items.indexWhere((i) => i.id == item.id);
    if (index >= 0) items[index] = updated;
    await _service.save(items);
    recordStreakActivity();

    active.value = null;
    Get.back();
    Get.snackbar(
      'مرتل القرآن',
      'المراجعة القادمة: ${dueLabel(updated)}',
      snackPosition: SnackPosition.TOP,
    );
  }

  // ───────────── الصوت والتكرار ─────────────

  void setRepeatEach(int v) {
    repeatEach.value = v.clamp(1, 20).toInt();
    _storage.setInt('hifz_review_repeat_each', repeatEach.value);
  }

  void setRepeatPassage(int v) {
    repeatPassage.value = v.clamp(1, 5).toInt();
    _storage.setInt('hifz_review_repeat_passage', repeatPassage.value);
  }

  static const List<double> speeds = [0.75, 1.0, 1.25];

  Future<void> setSpeed(double v) async {
    speed.value = v;
    _storage.setDouble('hifz_review_speed', v);
    if (_audio.playingSelectionKey.value == _audioKey) {
      await _audio.audioPlayer.setSpeed(v);
    }
  }

  void setGap(int seconds) {
    gapSeconds.value = seconds.clamp(0, 10).toInt();
    _storage.setInt('hifz_review_gap', gapSeconds.value);
  }

  bool get isPlayingReview =>
      _audio.playingSelectionKey.value == _audioKey && _audio.isPlaying.value;

  /// قائمة الآيات للتشغيل: كل آية تُكرَّر [each] مرة متتالية، والمقطع كله
  /// يُكرَّر [passage] مرة. مرتفعة بحد أقصى حتى لا تثقل قائمة التشغيل.
  static List<AyahRef> buildPlaylist({
    required int surahId,
    required int start,
    required int end,
    required int each,
    required int passage,
  }) {
    final result = <AyahRef>[];
    for (var p = 0; p < passage; p++) {
      for (var a = start; a <= end; a++) {
        for (var r = 0; r < each; r++) {
          if (result.length >= _maxPlaylistItems) return result;
          result.add(AyahRef(surahId, a));
        }
      }
    }
    return result;
  }

  Future<void> playAudio() async {
    final item = active.value;
    if (item == null) return;
    final refs = buildPlaylist(
      surahId: item.surahId,
      start: item.startAyah,
      end: item.endAyah,
      each: repeatEach.value,
      passage: repeatPassage.value,
    );
    await _audio.playAyahSelection(
      selectionKey: _audioKey,
      albumTitle: 'مراجعة الحفظ — ${surahLabel(item)}',
      ayahs: refs,
      gap: Duration(seconds: gapSeconds.value),
    );
    await _audio.audioPlayer.setSpeed(speed.value);
  }

  Future<void> togglePlayPause() async {
    if (_audio.playingSelectionKey.value != _audioKey) {
      await playAudio();
    } else if (_audio.isPlaying.value) {
      await _audio.audioPlayer.pause();
    } else {
      await _audio.audioPlayer.play();
    }
  }

  Future<void> seekPrevious() => _audio.audioPlayer.seekToPrevious();
  Future<void> seekNext() => _audio.audioPlayer.seekToNext();

  Future<void> stopAudio() async {
    if (_audio.playingSelectionKey.value == _audioKey) {
      await _audio.stopSelection();
    }
  }

  String _arabicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => digits[int.parse(c)]).join();
  }
}
