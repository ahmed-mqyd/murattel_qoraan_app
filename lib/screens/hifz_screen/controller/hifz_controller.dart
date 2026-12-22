import 'package:murattel_qoraan_app/core/services/recitation_evaluator.dart';
import 'package:murattel_qoraan_app/core/services/streak_service.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../core/models/surah_meta.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../suluk_screen/controller/suluk_controller.dart';

class HifzController extends GetxController {
  // حالات الشاشة
  final RxBool isLoading = false.obs;
  final RxBool isRecording = false.obs;
  final RxBool hasResult = false.obs;

  final RxDouble score = 0.0.obs;
  final RxString surahName = 'سورة الفَاتِحَة'.obs;
  final RxString ayahRange = '١ - ٧'.obs;
  final RxList<EvaluationWord> evaluationWords = <EvaluationWord>[].obs;
  final RxList<String> tips = <String>[].obs;
  final RxString transcription = ''.obs;

  // التعرف اللحظي على الكلام (Speech to Text) — المستهلك الوحيد للميكروفون
  final stt.SpeechToText _speech = stt.SpeechToText();
  final RxString liveText = ''.obs;
  final RxBool isSpeechAvailable = false.obs;
  final RxBool speechInitFailed = false.obs;
  String? _arabicLocaleId;

  // تجميع النص عبر جلسات الاستماع المتعاقبة: جلسة التعرف على أندرويد تنتهي
  // تلقائياً عند أول وقفة، فنعيد تشغيلها ونجمع النص المؤكد أولاً بأول.
  String _finalizedText = '';
  String _currentPartial = '';
  bool _keepListening = false;
  bool _restartScheduled = false;

  // رقم جلسة التقييم — يُلغي نتائج المعالجة المتأخرة بعد ضغط "حاول مرة أخرى"
  int _evalSession = 0;

  // تحديد الآيات للتسميع
  final RxInt startAyah = 1.obs;
  final RxInt endAyah = 7.obs;
  final RxInt totalVerses = 7.obs;

  // قائمة السور — مشتقة من السجل المركزي في core/models/surah_meta.dart
  List<Map<String, dynamic>> get rawSurahs => SurahMetas.all
      .map((s) => {'id': s.id, 'name': s.arabicName, 'verses': s.verseCount})
      .toList();

  List<String> get availableSurahs =>
      rawSurahs.map((e) => 'سورة ${e['name']}').toList();

  @override
  void onInit() {
    super.onInit();
    // Default config initialization for Al-Fatiha
    totalVerses.value = 7;
    startAyah.value = 1;
    endAyah.value = 7;
    updateRange();
    initSpeech();
  }

  @override
  void onClose() {
    _keepListening = false;
    _speech.stop();
    super.onClose();
  }

  Future<void> initSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
      isSpeechAvailable.value = available;
      speechInitFailed.value = !available;
      if (available) {
        // اختيار أول لهجة عربية متاحة على الجهاز، وإلا لغة النظام الافتراضية
        final locales = await _speech.locales();
        for (final locale in locales) {
          if (locale.localeId.toLowerCase().startsWith('ar')) {
            _arabicLocaleId = locale.localeId;
            break;
          }
        }
      }
    } catch (e) {
      debugPrint('Speech init failed: $e');
      isSpeechAvailable.value = false;
      speechInitFailed.value = true;
    }
  }

  void _onSpeechStatus(String status) {
    debugPrint('Speech status: $status');
    if (status == 'done' || status == 'notListening') {
      _scheduleListenRestart();
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    debugPrint('Speech error: ${error.errorMsg}');
    // أخطاء مثل error_speech_timeout تنهي الجلسة — نعيد تشغيلها ما دام التسميع مستمراً
    _scheduleListenRestart();
  }

  void _scheduleListenRestart() {
    if (!_keepListening || !isRecording.value || _restartScheduled) return;
    _restartScheduled = true;
    Future.delayed(const Duration(milliseconds: 350), () async {
      _restartScheduled = false;
      if (!_keepListening || !isRecording.value) return;
      _commitPartial();
      try {
        await _listenOnce();
      } catch (e) {
        debugPrint('Listen restart failed: $e');
      }
    });
  }

  Future<void> _listenOnce() {
    return _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: stt.SpeechListenOptions(
        localeId: _arabicLocaleId,
        partialResults: true,
        cancelOnError: false,
        // مهلات متسامحة مع وقفات التنفس والتدبر أثناء الترتيل؛ وإن أنهى
        // النظام الجلسة قبلها فآلية إعادة التشغيل أعلاه تتكفل بالاستمرار
        listenFor: const Duration(minutes: 10),
        pauseFor: const Duration(seconds: 60),
        listenMode: stt.ListenMode.dictation,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (result.finalResult) {
      if (words.isNotEmpty) {
        _finalizedText = _finalizedText.isEmpty
            ? words
            : '$_finalizedText $words';
      }
      _currentPartial = '';
    } else {
      _currentPartial = words;
    }
    _updateLiveText();
  }

  void _commitPartial() {
    if (_currentPartial.trim().isNotEmpty) {
      _finalizedText = _finalizedText.isEmpty
          ? _currentPartial.trim()
          : '$_finalizedText ${_currentPartial.trim()}';
      _currentPartial = '';
      _updateLiveText();
    }
  }

  void _updateLiveText() {
    if (_currentPartial.isEmpty) {
      liveText.value = _finalizedText;
    } else if (_finalizedText.isEmpty) {
      liveText.value = _currentPartial;
    } else {
      liveText.value = '$_finalizedText $_currentPartial';
    }
  }

  void reset() {
    _evalSession++;
    if (isRecording.value) {
      _keepListening = false;
      _speech.stop();
    }
    hasResult.value = false;
    isRecording.value = false;
    isLoading.value = false;
    score.value = 0.0;
    transcription.value = '';
    liveText.value = '';
    _finalizedText = '';
    _currentPartial = '';
    evaluationWords.clear();
    tips.clear();
  }

  void selectSurah(String name) {
    final searchName = _stripTashkeel(name.replaceFirst('سورة ', '').trim());
    final meta = rawSurahs.firstWhere(
      (element) => _stripTashkeel(element['name'] as String) == searchName,
    );
    surahName.value = name;
    totalVerses.value = meta['verses'] as int;
    startAyah.value = 1;
    endAyah.value = totalVerses.value > 5 ? 5 : totalVerses.value;
    updateRange();
    reset();
  }

  void updateRange() {
    ayahRange.value = _toArabicRange('${startAyah.value}-${endAyah.value}');
  }

  void nextAyahRange() {
    if (endAyah.value >= totalVerses.value) {
      Get.snackbar(
        'مرتل القرآن',
        'لقد وصلت لنهاية السورة',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF003527),
        colorText: Colors.white,
      );
      return;
    }

    final currentRangeSize = endAyah.value - startAyah.value + 1;
    final int nextStart = endAyah.value + 1;
    int nextEnd = nextStart + currentRangeSize - 1;
    if (nextEnd > totalVerses.value) {
      nextEnd = totalVerses.value;
    }

    startAyah.value = nextStart;
    endAyah.value = nextEnd;
    updateRange();
    reset();
  }

  String _toArabicRange(String input) {
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '-'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '-'];
    String result = input;
    for (int i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], arabic[i]);
    }
    return result;
  }

  // بدء التسميع — التعرف على الكلام هو المستهلك الوحيد للميكروفون
  // (تشغيل مسجّل ملفات بالتوازي معه يجعل أحدهما يستلم صمتاً على أندرويد 10+)
  Future<void> startRecording() async {
    if (isRecording.value) return;
    try {
      if (!isSpeechAvailable.value) {
        await initSpeech();
      }
      if (!isSpeechAvailable.value) {
        Get.snackbar(
          'صلاحية الميكروفون',
          'التعرف على الكلام غير متاح. يرجى منح صلاحية الميكروفون من إعدادات الهاتف والتأكد من تفعيل خدمات التعرف على الكلام.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFBA1A1A),
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
        return;
      }

      _finalizedText = '';
      _currentPartial = '';
      liveText.value = '';
      hasResult.value = false;
      _keepListening = true;
      isRecording.value = true;
      await _listenOnce();
    } catch (e) {
      _keepListening = false;
      isRecording.value = false;
      Get.snackbar('خطأ', 'فشل في بدء التسميع: $e');
    }
  }

  // إيقاف التسميع وبدء التقييم
  Future<void> stopRecording() async {
    if (!isRecording.value) return;
    _keepListening = false;
    isRecording.value = false;
    try {
      await _speech.stop();
    } catch (e) {
      debugPrint('Speech stop error: $e');
    }

    // مهلة قصيرة حتى يصل آخر نص مؤكد من محرك التعرف بعد الإيقاف
    await Future.delayed(const Duration(milliseconds: 700));
    _commitPartial();

    final recited = _finalizedText.trim();
    if (recited.isEmpty) {
      Get.snackbar(
        'مرتل القرآن',
        'لم يتم التقاط أي تلاوة — رتّل بصوت واضح قريباً من الميكروفون ثم أعد المحاولة.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFFBA1A1A),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
      return;
    }

    isLoading.value = true;
    final int session = ++_evalSession;
    try {
      final targetWords = await _fetchTargetDisplayWords();
      final evaluation = RecitationEvaluator.evaluate(
        targetWords,
        recited,
        ayahOfWord: _targetAyahs,
        wordInAyah: _targetWordInAyah,
      );
      if (session != _evalSession) return;

      score.value = evaluation.score;
      evaluatedSurahId.value = _currentSurahId();
      evaluationWords.value = evaluation.words;
      transcription.value = recited;
      tips.value = _buildLocalTips(evaluation);
      hasResult.value = true;

      // Track the recited verses if the score is passing (>= 75%)
      if (score.value >= 75.0) {
        _trackRecitedVerses();
        _saveHifzSessionStats(score.value);
      }
    } catch (e) {
      debugPrint('Hifz evaluation error: $e');
      Get.snackbar(
        'مرتل القرآن',
        'تعذر تحميل نص الآيات للمقارنة — تحقق من اتصال الإنترنت ثم أعد المحاولة.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFFBA1A1A),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    } finally {
      isLoading.value = false;
    }
  }

  int _currentSurahId() {
    final searchName = _stripTashkeel(
      surahName.value.replaceFirst('سورة ', '').trim(),
    );
    final meta = rawSurahs.firstWhere(
      (element) => _stripTashkeel(element['name'] as String) == searchName,
    );
    return meta['id'] as int;
  }

  /// جلب كلمات المقطع المستهدف (نص مبسط بالتشكيل) مع كاش محلي للسورة كاملة
  /// حتى يعمل التسميع المتكرر بدون إنترنت بعد أول تحميل.
  List<int> _targetAyahs = [];
  List<int> _targetWordInAyah = [];

  /// سورة آخر تقييم (لفتح تدريب نطق الكلمات المظللة).
  final RxInt evaluatedSurahId = 0.obs;

  Future<List<String>> _fetchTargetDisplayWords() async {
    final surahId = _currentSurahId();
    final prefs = Get.find<AppStorage>();
    final cacheKey = 'hifz_surah_text_simple_$surahId';

    List<String>? ayahTexts;
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      try {
        ayahTexts = List<String>.from(jsonDecode(cached));
      } catch (_) {
        ayahTexts = null;
      }
    }

    if (ayahTexts == null) {
      final url = Uri.parse(
        'https://api.alquran.cloud/v1/surah/$surahId/quran-simple',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('Failed to load Quranic text: ${response.statusCode}');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final ayahs = data['data']['ayahs'] as List;
      ayahTexts = ayahs.map((a) => a['text'] as String).toList();

      // الـ API يدمج البسملة داخل نص الآية الأولى لكل سورة (عدا الفاتحة حيث
      // هي الآية الأولى نفسها، والتوبة بلا بسملة) — نحذفها كي لا تُحسب خطأً
      if (surahId != 1 && ayahTexts.isNotEmpty) {
        ayahTexts[0] = _stripLeadingBasmala(ayahTexts[0]);
      }
      await prefs.setString(cacheKey, jsonEncode(ayahTexts));
    }

    final int start = startAyah.value.clamp(1, ayahTexts.length).toInt();
    final int end = endAyah.value.clamp(start, ayahTexts.length).toInt();
    final slice = ayahTexts.sublist(start - 1, end);
    final words = <String>[];
    _targetAyahs = [];
    _targetWordInAyah = [];
    for (var k = 0; k < slice.length; k++) {
      final ayahWords = slice[k]
          .split(RegExp(r'\s+'))
          .where((w) => w.trim().isNotEmpty)
          .toList();
      for (var w = 0; w < ayahWords.length; w++) {
        words.add(ayahWords[w]);
        _targetAyahs.add(start + k);
        _targetWordInAyah.add(w + 1);
      }
    }
    return words;
  }

  String _stripLeadingBasmala(String text) {
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.length < 5) return text;
    final head = words.take(4).map(RecitationEvaluator.normalize).join(' ');
    if (head == 'بسم الله الرحمن الرحيم') {
      return words.sublist(4).join(' ');
    }
    return text;
  }

  List<String> _buildLocalTips(RecitationResult evaluation) {
    final wrong = evaluation.words
        .where((w) => w.status == WordStatus.wrong)
        .map((w) => w.text)
        .toList();
    final missed = evaluation.words
        .where((w) => w.status == WordStatus.missed)
        .map((w) => w.text)
        .toList();
    if (wrong.isEmpty && missed.isEmpty && evaluation.extras.isEmpty) {
      return [
        'ما شاء الله، تسميع متقن بدون أخطاء! ثبّت حفظك بإعادة التسميع غداً.',
      ];
    }
    final localTips = <String>[];
    if (wrong.isNotEmpty) {
      localTips.add(
        'راجع نطق الكلمات المظللة بالأحمر (سمع التطبيق غيرها): ${wrong.take(6).join('، ')}',
      );
    }
    if (missed.isNotEmpty) {
      localTips.add(
        'كلمات فاتتك ولم تُنطق (مظللة بالبرتقالي): ${missed.take(6).join('، ')}',
      );
    }
    if (evaluation.extras.isNotEmpty) {
      localTips.add(
        'نطقتَ كلمات زائدة عن المقطع: ${evaluation.extras.take(6).join('، ')}',
      );
    }
    if (evaluation.trailingMissed >= 3) {
      localTips.add(
        'يبدو أنك توقفت قبل إتمام المقطع — راجع الآيات الأخيرة من المصحف ثم أعد التسميع.',
      );
    }
    if (evaluation.score < 60) {
      localTips.add(
        'اقرأ المقطع من المصحف قراءة متأنية عدة مرات قبل إعادة التسميع.',
      );
    }
    localTips.add(
      'استمع لتلاوة قارئك المفضل لهذا المقطع ثم سمّع مرة أخرى لتثبيت الحفظ.',
    );
    localTips.add(
      'ملاحظة: التعرف على الكلام قد يخطئ في التقاط كلمة سليمة، فاعتبر التظليل مؤشراً لا حكماً.',
    );
    return localTips;
  }

  void _trackRecitedVerses() {
    try {
      final prefs = Get.find<AppStorage>();
      final todayStr = DateTime.now().toIso8601String().split('T')[0];
      final readKey = 'verses_read_$todayStr';
      final readListKey = 'unique_verses_read_list_$todayStr';

      final List<String> readList = prefs.getStringList(readListKey) ?? [];

      final surahId = _currentSurahId();

      bool addedAny = false;
      for (int i = startAyah.value; i <= endAyah.value; i++) {
        final String ayahIdStr = '$surahId-$i';
        if (!readList.contains(ayahIdStr)) {
          readList.add(ayahIdStr);
          addedAny = true;
        }
      }

      if (addedAny) {
        prefs.setStringList(readListKey, readList);
        prefs.setInt(readKey, readList.length);

        // Also update total verses count
        final totalKey = 'total_verses_read';
        final totalRead = prefs.getInt(totalKey) ?? 0;
        prefs.setInt(
          totalKey,
          totalRead + (endAyah.value - startAyah.value + 1),
        );

        // Update streak logic
        _updateStreak(prefs, todayStr);

        // Refresh Home Controller and Suluk Controller if registered
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().refreshData();
        }
        if (Get.isRegistered<SulukController>()) {
          Get.find<SulukController>().loadStats();
        }
      }
    } catch (e) {
      debugPrint('Error tracking recited verses: $e');
    }
  }

  void _updateStreak(AppStorage prefs, String todayStr) {
    StreakService(prefs).record(DateTime.parse(todayStr));
  }

  void _saveHifzSessionStats(double sessionScore) {
    try {
      final prefs = Get.find<AppStorage>();
      // زيادة عداد الجلسات
      final sessions = (prefs.getInt('hifz_sessions_count') ?? 0) + 1;
      prefs.setInt('hifz_sessions_count', sessions);
      // تحديث أعلى نتيجة
      final best = prefs.getDouble('hifz_best_score') ?? 0.0;
      if (sessionScore > best) {
        prefs.setDouble('hifz_best_score', sessionScore);
      }
      // تحديث SulukController وفحص الأوسمة
      if (Get.isRegistered<SulukController>()) {
        final suluk = Get.find<SulukController>();
        suluk.loadStats();
        suluk.checkAchievementsPublic();
      }
    } catch (e) {
      debugPrint('Error saving hifz session stats: $e');
    }
  }

  String _stripTashkeel(String input) {
    return input.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
  }
}
