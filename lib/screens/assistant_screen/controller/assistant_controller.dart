import 'package:murattel_qoraan_app/screens/mushaf_page_screen/controller/mushaf_page_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/models/reciter.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/assistant_parser.dart';
import 'package:murattel_qoraan_app/core/services/audio_download_service.dart';
import 'package:murattel_qoraan_app/core/services/hifz_progress.dart';
import 'package:murattel_qoraan_app/core/services/hifz_review_service.dart';
import 'package:murattel_qoraan_app/core/services/streak_service.dart';
import 'package:murattel_qoraan_app/core/services/quran_index.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/screens/settings_screen/controller/settings_controller.dart';

class AssistantController extends GetxController {
  final input = TextEditingController();

  /// طلب ينتظر التأكيد (تنزيل أو تغيير القارئ).
  final pending = <AssistantCommand>[].obs;
  final notUnderstood = false.obs;

  /// رسالة نتيجة أمر لا ينقل إلى شاشة أخرى.
  final message = ''.obs;
  final results = <AyahHit>[].obs;
  final isListening = false.obs;

  final _speech = SpeechToText();
  QuranIndex? _index;

  static const suggestions = [
    'افتح سورة الكهف',
    'شغّل سورة الملك',
    'حمّل سورة الواقعة بصوت فارس عباد',
    'أذكار الصباح',
    'ابدأ مراجعة اليوم',
    'متى الصلاة القادمة؟',
    'آيات فيها الصبر',
    'تابع من حيث وقفت',
  ];

  static const _screens = <AssistantAction, (String, String?)>{
    AssistantAction.review: (Routes.hifzReview, null),
    AssistantAction.practice: (Routes.hifzPractice, null),
    AssistantAction.azkarMorning: (Routes.azkar, 'morning'),
    AssistantAction.azkarEvening: (Routes.azkar, 'evening'),
    AssistantAction.azkarLibrary: (Routes.azkarLibrary, null),
    AssistantAction.prayerTimes: (Routes.prayerTimes, null),
    AssistantAction.qibla: (Routes.qibla, null),
    AssistantAction.tasbeeh: (Routes.tasbeeh, null),
    AssistantAction.downloads: (Routes.downloads, null),
    AssistantAction.dailyAyah: (Routes.dailyAyah, null),
    AssistantAction.tajweed: (Routes.tajweed, null),
    AssistantAction.mutashabihat: (Routes.mutashabihat, null),
    AssistantAction.backup: (Routes.backup, null),
    AssistantAction.dhikrCompanion: (Routes.dhikrCompanion, null),
  };

  @override
  void onClose() {
    _speech.cancel();
    input.dispose();
    super.onClose();
  }

  void submit(String text) {
    input.text = text;
    pending.clear();
    results.clear();
    message.value = '';
    final commands = AssistantParser.parse(text);
    notUnderstood.value = commands.isEmpty;
    if (commands.isEmpty) return;

    if (needsConfirmation(commands)) {
      pending.assignAll(commands);
    } else {
      execute(commands);
    }
  }

  bool needsConfirmation(List<AssistantCommand> commands) => commands.any(
    (c) =>
        c.action == AssistantAction.downloadSurah ||
        c.action == AssistantAction.deleteDownload ||
        c.corrected ||
        _newReciter(c) != null,
  );

  /// القارئ المطلوب إن كان غير المختار حالياً.
  Reciter? _newReciter(AssistantCommand command) {
    final reciter = command.reciter;
    // الحذف لا يغيّر القارئ المختار
    if (reciter == null || command.action == AssistantAction.deleteDownload) {
      return null;
    }
    final current = Reciters.selected(Get.find<AppStorage>());
    return reciter.key == current.key ? null : reciter;
  }

  /// وصف ما سيُنفَّذ، لعرضه قبل التأكيد.
  List<String> describe(List<AssistantCommand> commands) {
    final lines = <String>[];
    if (commands.any((c) => c.corrected)) {
      lines.add('هل تقصد سورة ${commands.first.surah!.arabicName}؟');
    }
    for (final c in commands) {
      final name = c.surah?.arabicName;
      lines.add(switch (c.action) {
        AssistantAction.openSurah => 'أفتح سورة $name',
        AssistantAction.playSurah => 'أشغّل سورة $name',
        AssistantAction.downloadSurah =>
          'أحمّل سورة $name (يستهلك من بيانات الإنترنت)',
        AssistantAction.deleteDownload =>
          'أحذف من الجهاز سورة $name بصوت ${_reciterOf(c).arabicName}',
        AssistantAction.practice => 'أفتح تدريب الحفظ على سورة $name',
        _ => '',
      });
    }
    for (final c in commands) {
      final reciter = _newReciter(c);
      if (reciter != null) {
        lines.add('ويصبح قارئك المختار: ${reciter.arabicName}');
        break;
      }
    }
    return lines;
  }

  Reciter _reciterOf(AssistantCommand command) =>
      command.reciter ?? Reciters.selected(Get.find<AppStorage>());

  Future<void> _delete(AssistantCommand command) async {
    final reciter = _reciterOf(command);
    final surah = command.surah!;
    final names = await AudioDownloadService.existingFileNames(reciter);
    if (AudioDownloadService.surahState(reciter, surah.id, names) ==
        SurahDownloadState.notDownloaded) {
      message.value =
          'سورة ${surah.arabicName} غير محمّلة بصوت ${reciter.arabicName}.';
      return;
    }
    await AudioDownloadService.deleteSurah(reciter, surah.id);
    await Get.find<AudioController>().forceRebuildPlaylist();
    message.value = 'حُذفت سورة ${surah.arabicName}.';
  }

  Future<void> confirm() async {
    final commands = pending.toList();
    pending.clear();
    await execute(commands);
  }

  /// إملاء الأمر بالصوت (يتبع محرك الهاتف، ويظهر النص للتصحيح).
  Future<void> toggleListening() async {
    if (isListening.value) {
      isListening.value = false;
      await _speech.stop();
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          isListening.value = false;
        }
      },
      onError: (_) => isListening.value = false,
    );
    if (!available) {
      message.value = 'التعرف الصوتي غير متاح على هذا الجهاز أو لم يُسمح به.';
      return;
    }
    final locales = await _speech.locales();
    final arabic = locales
        .where((l) => l.localeId.toLowerCase().startsWith('ar'))
        .firstOrNull;
    isListening.value = true;
    await _speech.listen(
      onResult: (result) {
        input.text = result.recognizedWords;
        if (result.finalResult) {
          isListening.value = false;
          submit(result.recognizedWords);
        }
      },
      listenOptions: SpeechListenOptions(localeId: arabic?.localeId),
    );
  }

  Future<void> openAyah(int surahId, int ayah) => Get.toNamed(
    Routes.mushafReader,
    arguments: {
      'id': surahId,
      'name': SurahMetas.byId(surahId).arabicName,
      'initialAyahIndex': ayah - 1,
    },
  )!;

  Future<QuranIndex> _quran() async => _index ??= await QuranIndex.load();

  /// الأوامر التي لا تحتاج سورة ولا شاشة ثابتة. تعيد true إن نفّذتها.
  Future<bool> _executeOther(AssistantCommand command) async {
    switch (command.action) {
      case AssistantAction.deleteDownload:
        await _delete(command);
      case AssistantAction.progress:
        final prefs = Get.find<AppStorage>();
        final ayahs = HifzProgress.totalAyahs(HifzReviewService(prefs).load());
        message.value =
            'آيات في مراجعة حفظك: $ayahs، وسلسلة أيامك: '
            '${StreakService(prefs).current}.';
      case AssistantAction.searchQuran:
        results.assignAll((await _quran()).search(command.query!));
        message.value = results.isEmpty
            ? 'لم أجد آية فيها «${command.query}».'
            : 'النتائج: ${results.length}';
      case AssistantAction.openPage:
      case AssistantAction.openJuz:
        final isPage = command.action == AssistantAction.openPage;
        final hit = (await _quran()).firstAyah(
          page: isPage ? command.number : null,
          juz: isPage ? null : command.number,
        );
        if (hit != null) await openAyah(hit.surahId, hit.ayah);
      case AssistantAction.continueReading:
        final prefs = Get.find<AppStorage>();
        final surahId = prefs.getInt('bookmark_surah_id');
        if (surahId == null) {
          message.value = 'لا يوجد موضع محفوظ بعد. ضع علامة على آية أولاً.';
        } else {
          await openAyah(
            surahId,
            (prefs.getInt('bookmark_ayah_index') ?? 0) + 1,
          );
        }
      case AssistantAction.stopAudio:
        await Get.find<AudioController>().audioPlayer.pause();
        message.value = 'أُوقف التشغيل.';
      case AssistantAction.darkMode:
      case AssistantAction.lightMode:
        await Get.find<ThemeController>().setThemeMode(
          command.action == AssistantAction.darkMode ? 'dark' : 'light',
        );
        message.value = 'تم تغيير المظهر.';
      case AssistantAction.biggerFont:
      case AssistantAction.smallerFont:
        final prefs = Get.find<AppStorage>();
        final step = command.action == AssistantAction.biggerFont
            ? 0.15
            : -0.15;
        final zoom =
            ((prefs.getDouble(MushafPageController.zoomKey) ?? 1) + step).clamp(
              MushafPageController.minZoom,
              MushafPageController.maxZoom,
            );
        await prefs.setDouble(MushafPageController.zoomKey, zoom);
        message.value = 'حجم خط المصحف: ${(zoom * 100).round()}٪';
      default:
        return false;
    }
    return true;
  }

  Future<void> execute(List<AssistantCommand> commands) async {
    final first = commands.first;
    final surah = first.surah;
    if (await _executeOther(first)) return;

    if (surah != null && first.action == AssistantAction.practice) {
      await Get.toNamed(Routes.hifzPractice, arguments: surah.id);
      return;
    }
    if (surah == null) {
      final (route, argument) = _screens[first.action]!;
      await Get.toNamed(route, arguments: argument);
      return;
    }

    for (final c in commands) {
      final reciter = _newReciter(c);
      if (reciter != null) {
        await _useReciter(reciter);
        break;
      }
    }

    bool wants(AssistantAction a) => commands.any((c) => c.action == a);
    final ayah = commands.map((c) => c.ayah).nonNulls.firstOrNull;
    await Get.toNamed(
      Routes.mushafReader,
      arguments: {
        'id': surah.id,
        'name': surah.arabicName,
        'initialAyahIndex': ayah == null ? -1 : ayah - 1,
        'autoPlay': wants(AssistantAction.playSurah),
        'autoDownload': wants(AssistantAction.downloadSurah),
      },
    );
  }

  Future<void> _useReciter(Reciter reciter) async {
    if (Get.isRegistered<SettingsController>()) {
      await Get.find<SettingsController>().updateReciter(reciter.key);
    } else {
      await Get.find<AppStorage>().setString(Reciters.prefsKey, reciter.key);
    }
    // قائمة التشغيل المبنية بالقارئ السابق يجب أن تُبنى من جديد
    final audio = Get.find<AudioController>();
    await audio.stopSelection();
    audio.playingSurahId.value = -1;
  }
}
