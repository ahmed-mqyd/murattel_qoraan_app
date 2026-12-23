import 'dart:math';

import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_companion.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// بطاقة «رفيق الذكر»: ذكر عشوائي مع «استمع» و«ذكر آخر» ومشغّل بسيط.
class DhikrCompanionController extends GetxController {
  static const String _audioKey = 'dhikr_companion';

  final _random = Random();
  AudioController get _audio => Get.find<AudioController>();

  final item = Rxn<DhikrItem>();
  final failed = false.obs;

  /// الأنواع التي فعّلها المستخدم في الإعدادات؛ إن لم يفعّل شيئاً فكلها.
  Set<String>? get _onlyKeys {
    final keys = SpokenReminderService(Get.find<AppStorage>()).enabledKeys;
    return keys.isEmpty ? null : keys;
  }

  @override
  void onInit() {
    super.onInit();
    next();
  }

  bool get hasAudio =>
      item.value != null && DhikrCompanion.assetFor(item.value!) != null;

  /// هل المقطع الجاري (للذكر الحالي) هو من هذه الشاشة؟
  bool get isOwner => _audio.playingSelectionKey.value == _audioKey;

  void next() {
    item.value = DhikrCompanion.pick(
      random: _random,
      onlyKeys: _onlyKeys,
      exclude: item.value,
    );
    failed.value = false;
    if (isOwner) _audio.stopSelection();
  }

  Future<void> listen() async {
    final current = item.value;
    final path = current == null ? null : DhikrCompanion.assetFor(current);
    if (current == null || path == null) return;
    // لا نقطع تلاوة أو صوتاً يعمل الآن
    if (_audio.isPlaying.value && !isOwner) {
      Get.snackbar(
        'رفيق الذكر',
        'هناك تلاوة تعمل الآن. أوقفها ثم استمع إلى الذكر.',
        snackPosition: SnackPosition.TOP,
      );
      return;
    }
    await _play(current.title, path);
  }

  Future<void> _play(String title, String path) async {
    failed.value = false;
    try {
      await _audio.playAssetClip(
        selectionKey: _audioKey,
        title: title,
        assetPath: path,
      );
    } catch (_) {
      failed.value = true;
    }
  }

  Future<void> togglePlayPause() async {
    if (!isOwner) return;
    if (_audio.isPlaying.value) {
      await _audio.audioPlayer.pause();
    } else {
      await _audio.audioPlayer.play();
    }
  }

  Future<void> stop() async {
    if (isOwner) await _audio.stopSelection();
  }

  @override
  void onClose() {
    if (isOwner) _audio.stopSelection();
    super.onClose();
  }
}
