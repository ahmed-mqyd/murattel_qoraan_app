import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_bubble_service.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

class SpokenRemindersController extends GetxController {
  late final SpokenReminderService _service = SpokenReminderService(
    Get.find<AppStorage>(),
  );

  late final DhikrBubbleService _bubble = DhikrBubbleService(
    Get.find<AppStorage>(),
  );

  final bubbleEnabled = false.obs;
  final bubbleRight = true.obs;
  final bubbleDenied = false.obs;

  final enabled = <String, bool>{}.obs;
  final quietStart = (22 * 60).obs;
  final quietEnd = (5 * 60).obs;
  final maxPerDay = 0.obs;

  @override
  void onInit() {
    super.onInit();
    for (final t in kSpokenTypes) {
      enabled[t.key] = _service.isEnabled(t.key);
    }
    bubbleEnabled.value = _bubble.enabled;
    bubbleRight.value = _bubble.onRight;
    quietStart.value = _service.quietStart;
    quietEnd.value = _service.quietEnd;
    maxPerDay.value = _service.maxPerDay;
  }

  Future<void> toggleBubble(bool value) async {
    bubbleDenied.value = false;
    if (value) {
      final ok = await _bubble.enable();
      bubbleEnabled.value = ok;
      bubbleDenied.value = !ok;
    } else {
      await _bubble.disable();
      bubbleEnabled.value = false;
    }
  }

  Future<void> setBubbleSide({required bool right}) async {
    bubbleRight.value = right;
    await _bubble.setSide(right: right);
  }

  Future<void> toggle(String key, bool value) async {
    enabled[key] = value;
    await _service.setEnabled(key, value);
    await _service.reschedule();
  }

  Future<void> setQuiet({int? start, int? end}) async {
    if (start != null) quietStart.value = start;
    if (end != null) quietEnd.value = end;
    await _service.setQuiet(quietStart.value, quietEnd.value);
    await _service.reschedule();
  }

  Future<void> setMaxPerDay(int value) async {
    maxPerDay.value = value;
    await _service.setMaxPerDay(value);
    await _service.reschedule();
  }

  static String formatMinutes(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }
}
