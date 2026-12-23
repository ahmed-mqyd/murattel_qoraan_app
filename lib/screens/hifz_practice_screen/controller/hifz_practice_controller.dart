import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/services/hifz_progress.dart';
import 'package:murattel_qoraan_app/core/services/hifz_review_service.dart';
import 'package:murattel_qoraan_app/core/services/next_ayah_quiz.dart';
import 'package:murattel_qoraan_app/core/services/quran_text_service.dart';
import 'package:murattel_qoraan_app/core/services/streak_service.dart';
import 'package:murattel_qoraan_app/core/services/teacher_report.dart';
import 'package:murattel_qoraan_app/screens/suluk_screen/controller/suluk_controller.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// يسجّل نشاط اليوم في سلسلة الأيام ويحدّث شاشة السلوك والأوسمة إن كانت مفتوحة.
void recordStreakActivity() {
  if (!Get.isRegistered<AppStorage>()) return;
  StreakService(Get.find<AppStorage>()).record();
  if (Get.isRegistered<SulukController>()) {
    final suluk = Get.find<SulukController>();
    suluk.loadStats();
    suluk.checkAchievementsPublic();
  }
}

class HifzPracticeController extends GetxController {
  late final AppStorage _storage = Get.find<AppStorage>();
  late final QuranTextService _text = QuranTextService(_storage);

  // ───────────── التقدم ─────────────
  final progress = <SurahProgress>[].obs;
  final totalMemorized = 0.obs;
  final streak = 0.obs;

  // ───────────── الخطة اليومية ─────────────
  final dailyEnabled = false.obs;
  final dailyMinutes = (6 * 60).obs; // ٦:٠٠ صباحاً
  final dailyDue = 0.obs;

  // ───────────── الاختبار ─────────────
  final quizSurah = 1.obs;
  final questions = <NextAyahQuestion>[].obs;
  final current = 0.obs;
  final score = 0.obs;
  final answered = (-1).obs; // فهرس الخيار المختار، -1 = لم يُجَب
  final isLoading = false.obs;
  final loadFailed = false.obs;
  final tooShort = false.obs;

  bool get finished =>
      questions.isNotEmpty && current.value >= questions.length;

  @override
  void onInit() {
    super.onInit();
    dailyEnabled.value = _storage.getBool('hifz_daily_enabled') ?? false;
    dailyMinutes.value = _storage.getInt('hifz_daily_minutes') ?? 6 * 60;
    reloadProgress();
    // سورة طلبها المساعد تُختار في الاختبار
    final surahId = Get.arguments;
    if (surahId is int) quizSurah.value = surahId;
    streak.value = StreakService(_storage).current;
  }

  void reloadProgress() {
    final items = HifzReviewService(_storage).load();
    progress.assignAll(HifzProgress.bySurah(items));
    totalMemorized.value = HifzProgress.totalAyahs(items);
  }

  /// نص تقرير الحفظ لإرساله إلى معلّم (الاسم اختياري ولا يُحفظ).
  String teacherReport({String? name}) => TeacherReport.build(
    now: DateTime.now(),
    items: HifzReviewService(_storage).load(),
    streak: StreakService(_storage).current,
    totalVersesRead: _storage.getInt('total_verses_read') ?? 0,
    hifzSessions: _storage.getInt('hifz_sessions_count') ?? 0,
    bestScorePercent: _storage.getDouble('hifz_best_score') ?? 0,
    studentName: name,
  );

  // ───────────── جدولة التذكير اليومي ─────────────

  Future<void> setDaily(bool enabled) async {
    dailyEnabled.value = enabled;
    await _storage.setBool('hifz_daily_enabled', enabled);
    await _applyDaily();
  }

  Future<void> setDailyTime(int minutes) async {
    dailyMinutes.value = minutes;
    await _storage.setInt('hifz_daily_minutes', minutes);
    await _applyDaily();
  }

  Future<void> _applyDaily() async {
    if (dailyEnabled.value) {
      await NotificationServices.scheduleDailyHifz(
        dailyMinutes.value ~/ 60,
        dailyMinutes.value % 60,
      );
    } else {
      await NotificationServices.cancelDailyHifz();
    }
  }

  // ───────────── الاختبار ─────────────

  /// السور المتاحة للاختبار: ما فيه مقاطع محفوظة، وإلا كل السور.
  List<int> get quizSurahChoices {
    final ids = progress.map((p) => p.surahId).toList();
    if (ids.isEmpty) return [for (final s in SurahMetas.all) s.id];
    // السورة المطلوبة تظهر ولو لم تُضف إلى المراجعة بعد
    final requested = Get.arguments;
    if (requested is int && !ids.contains(requested)) ids.add(requested);
    return ids;
  }

  Future<void> startQuiz(int surahId) async {
    quizSurah.value = surahId;
    questions.clear();
    current.value = 0;
    score.value = 0;
    answered.value = -1;
    loadFailed.value = false;
    tooShort.value = false;
    isLoading.value = true;
    try {
      final ayahs = await _text.surahAyahs(surahId);
      final built = NextAyahQuiz.build(ayahs);
      if (built.isEmpty) {
        tooShort.value = true;
      } else {
        questions.assignAll(built);
      }
    } catch (e) {
      debugPrint('Quiz: فشل تحميل نص السورة: $e');
      loadFailed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void answer(int optionIndex) {
    if (answered.value != -1 || finished) return;
    answered.value = optionIndex;
    recordStreakActivity();
    if (optionIndex == questions[current.value].correctIndex) score.value++;
  }

  void next() {
    answered.value = -1;
    current.value++;
  }
}
