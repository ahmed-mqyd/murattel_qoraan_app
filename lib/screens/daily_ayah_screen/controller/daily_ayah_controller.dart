import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/services/daily_ayah_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

class DailyAyahController extends GetxController {
  final ayah = Rxn<DailyAyah>();
  final isLoading = true.obs;
  final failed = false.obs;

  static const String _enabledKey = 'daily_ayah_notify_enabled';
  static const String _minutesKey = 'daily_ayah_notify_minutes';

  final notifyEnabled = false.obs;
  final notifyMinutes = (7 * 60).obs;

  AppStorage get _storage => Get.find<AppStorage>();

  @override
  void onInit() {
    super.onInit();
    notifyEnabled.value = _storage.getBool(_enabledKey) ?? false;
    notifyMinutes.value = _storage.getInt(_minutesKey) ?? 7 * 60;
    load();
  }

  Future<void> setNotify(bool enabled) async {
    notifyEnabled.value = enabled;
    await _storage.setBool(_enabledKey, enabled);
    await _applyNotify();
  }

  Future<void> setNotifyTime(int minutes) async {
    notifyMinutes.value = minutes;
    await _storage.setInt(_minutesKey, minutes);
    await _applyNotify();
  }

  Future<void> _applyNotify() async {
    if (notifyEnabled.value) {
      await NotificationServices.scheduleDailyAyah(
        notifyMinutes.value ~/ 60,
        notifyMinutes.value % 60,
      );
    } else {
      await NotificationServices.cancelDailyAyah();
    }
  }

  Future<void> load() async {
    isLoading.value = true;
    failed.value = false;
    try {
      ayah.value = await DailyAyahService(
        Get.find<AppStorage>(),
      ).load(DateTime.now());
    } catch (e) {
      debugPrint('Daily ayah: فشل التحميل: $e');
      failed.value = true;
    } finally {
      isLoading.value = false;
    }
  }
}
