import 'dart:async';

import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/prayer_times_service.dart';
import 'package:murattel_qoraan_app/core/services/ramadan.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

class RamadanController extends GetxController {
  static const String suhoorKey = 'suhoor_minutes';
  static const String khatmasKey = 'ramadan_khatmas';

  final AppStorage _storage = Get.find<AppStorage>();
  late final PrayerTimesService _prayers = PrayerTimesService(_storage);

  final offset = 0.obs;

  /// دقائق التذكير قبل الفجر (صفر = متوقف).
  final suhoorMinutes = 0.obs;
  final khatmas = 1.obs;
  final done = <String>{}.obs;
  final now = DateTime.now().obs;
  Timer? _timer;

  int? get day => ramadanDay(now.value, offset: offset.value);
  int get daysLeft => daysUntilRamadan(now.value, offset: offset.value);
  List<int> get todayJuz => wirdJuz(day ?? 1, khatmas.value);

  String get _doneKey {
    final year = hijriFromGregorian(now.value, offset: offset.value).year;
    return 'ramadan_done_$year';
  }

  bool get todayDone => done.contains('$day');

  @override
  void onInit() {
    super.onInit();
    offset.value = _storage.getInt(kHijriOffsetKey) ?? 0;
    suhoorMinutes.value = _storage.getInt(suhoorKey) ?? 0;
    khatmas.value = _storage.getInt(khatmasKey) ?? 1;
    done.addAll(_storage.getStringList(_doneKey) ?? const []);
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => now.value = DateTime.now(),
    );
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  RamadanMoment? get nextMoment {
    DateTime? time(DateTime day, String key) {
      final raw = _prayers.adjustedTimings(day)?[key];
      return raw == null ? null : prayerDateTime(day, raw);
    }

    final today = now.value;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return nextRamadanMoment(
      today,
      fajr: time(today, 'Fajr'),
      maghrib: time(today, 'Maghrib'),
      tomorrowFajr: time(tomorrow, 'Fajr'),
    );
  }

  Future<void> setOffset(int value) async {
    offset.value = value.clamp(-2, 2);
    await _storage.setInt(kHijriOffsetKey, offset.value);
    await _prayers.scheduleFromCache();
  }

  Future<void> setSuhoor(int minutes) async {
    suhoorMinutes.value = minutes;
    await _storage.setInt(suhoorKey, minutes);
    await _prayers.scheduleFromCache();
  }

  Future<void> setKhatmas(int value) async {
    khatmas.value = value;
    await _storage.setInt(khatmasKey, value);
  }

  Future<void> toggleToday() async {
    final key = '$day';
    done.contains(key) ? done.remove(key) : done.add(key);
    await _storage.setStringList(_doneKey, done.toList());
  }

  void openWird(int juz) =>
      Get.toNamed(Routes.mushafReader, arguments: kJuzStartPages[juz - 1]);
}
