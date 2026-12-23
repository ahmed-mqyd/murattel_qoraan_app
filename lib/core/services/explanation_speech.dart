import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';

/// نطق **الشرح فقط** (التفسير والترجمة ودروس التجويد) بصوت الجهاز.
/// الآيات لا تُنطق آلياً أبداً؛ تُسمع بصوت القارئ.
class ExplanationSpeech {
  ExplanationSpeech._();

  static final FlutterTts _tts = FlutterTts();

  /// مفتاح ما يُنطق الآن (فارغ عند الصمت).
  static final RxString speaking = ''.obs;

  /// يحذف ما بين الأقواس القرآنية حتى لا يُنطق آلياً.
  static String withoutVerses(String text) => text
      .replaceAll(RegExp('﴿[^﴾]*﴾'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// يبدأ النطق، أو يوقفه إن كان النص نفسه يُنطق.
  static Future<void> toggle(
    String key,
    String text, {
    String language = 'ar-SA',
  }) async {
    if (speaking.value == key) return stop();
    try {
      if (Get.isRegistered<AudioController>()) {
        await Get.find<AudioController>().audioPlayer.pause();
      }
      await _tts.stop();
      if (await _tts.isLanguageAvailable(language) != true) {
        Get.snackbar(
          'مرتل القرآن',
          'صوت هذه اللغة غير مثبّت على جهازك. ثبّته من إعدادات تحويل النص '
              'إلى كلام.',
        );
        return;
      }
      await _tts.setLanguage(language);
      _tts.setCompletionHandler(() => speaking.value = '');
      _tts.setCancelHandler(() => speaking.value = '');
      speaking.value = key;
      await _tts.speak(withoutVerses(text));
    } catch (e) {
      speaking.value = '';
      debugPrint('ExplanationSpeech: $e');
      Get.snackbar('مرتل القرآن', 'تعذر نطق الشرح على هذا الجهاز.');
    }
  }

  static Future<void> stop() async {
    if (speaking.value.isEmpty) return;
    speaking.value = '';
    await _tts.stop();
  }
}
