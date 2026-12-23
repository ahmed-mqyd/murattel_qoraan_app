import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/models/reciter.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/assistant_parser.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/screens/settings_screen/controller/settings_controller.dart';

class AssistantController extends GetxController {
  final input = TextEditingController();

  /// طلب ينتظر التأكيد (تنزيل أو تغيير القارئ).
  final pending = <AssistantCommand>[].obs;
  final notUnderstood = false.obs;

  static const suggestions = [
    'افتح سورة الكهف',
    'شغّل سورة الملك',
    'حمّل سورة الواقعة بصوت فارس عباد',
    'أذكار الصباح',
    'ابدأ مراجعة اليوم',
    'متى الصلاة القادمة؟',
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
    input.dispose();
    super.onClose();
  }

  void submit(String text) {
    input.text = text;
    pending.clear();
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
    (c) => c.action == AssistantAction.downloadSurah || _newReciter(c) != null,
  );

  /// القارئ المطلوب إن كان غير المختار حالياً.
  Reciter? _newReciter(AssistantCommand command) {
    final reciter = command.reciter;
    if (reciter == null) return null;
    final current = Reciters.selected(Get.find<AppStorage>());
    return reciter.key == current.key ? null : reciter;
  }

  /// وصف ما سيُنفَّذ، لعرضه قبل التأكيد.
  List<String> describe(List<AssistantCommand> commands) {
    final lines = <String>[];
    for (final c in commands) {
      final name = c.surah?.arabicName;
      lines.add(switch (c.action) {
        AssistantAction.openSurah => 'أفتح سورة $name',
        AssistantAction.playSurah => 'أشغّل سورة $name',
        AssistantAction.downloadSurah =>
          'أحمّل سورة $name (يستهلك من بيانات الإنترنت)',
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

  Future<void> confirm() async {
    final commands = pending.toList();
    pending.clear();
    await execute(commands);
  }

  Future<void> execute(List<AssistantCommand> commands) async {
    final first = commands.first;
    final surah = first.surah;

    if (surah == null || first.action == AssistantAction.practice) {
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
