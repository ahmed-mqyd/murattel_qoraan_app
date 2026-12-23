import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:murattel_qoraan_app/core/location_services/location_services.dart';
import 'package:murattel_qoraan_app/core/services/prayer_times_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

class PrayerTimesController extends GetxController {
  final isLoading = true.obs;
  final prayerTimes = <String, String>{}.obs;
  final nextPrayerName = ''.obs;
  final nextPrayerTime = ''.obs;
  final locationName = 'جاري تحديد الموقع...'.obs;

  /// إعدادات الحساب الحالية (تُعرض في شاشة الضبط).
  final selectedMethod = 4.obs;
  final offsets = <String, int>{}.obs;

  late final AppStorage _storage = Get.find<AppStorage>();
  late final PrayerTimesService _service = PrayerTimesService(_storage);

  static const Map<String, String> _arabicNames = {
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  /// الصلوات المعتمدة لحساب «الصلاة القادمة» (دون الشروق).
  static const List<String> _prayerKeys = [
    'Fajr',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  @override
  void onInit() {
    super.onInit();
    selectedMethod.value = _service.method;
    offsets.assignAll(_service.offsets);
    fetchPrayerTimes();
  }

  Future<void> fetchPrayerTimes({bool forceRefresh = false}) async {
    isLoading.value = true;
    try {
      double? latitude = _storage.getDouble('cached_latitude');
      double? longitude = _storage.getDouble('cached_longitude');

      // GPS فقط عند الطلب الصريح أو إذا لم يكن لدينا موقع محفوظ
      if (forceRefresh || latitude == null || longitude == null) {
        await LocationServices.checkAndRequestPermission();
        await LocationServices.checkAndPromptLocationService();
        final Position? position = await LocationServices.determinePosition(
          accuracy: LocationAccuracy.high,
          timeout: const Duration(seconds: 10),
        );
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
          await _storage.setDouble('cached_latitude', latitude);
          await _storage.setDouble('cached_longitude', longitude);
          final city = await LocationServices.getCityName(latitude, longitude);
          if (city.isNotEmpty) {
            await _storage.setString('cached_city_name', city);
          }
        }
      }

      if (latitude == null || longitude == null) {
        locationName.value = 'يرجى تفعيل الموقع والاتصال بالإنترنت لأول مرة';
        return;
      }

      await _service.ensureCalendar(
        latitude: latitude,
        longitude: longitude,
        force: forceRefresh,
      );
      _showFromCache();
      // جدولة الأذان لعدة أيام قادمة — لا تعتمد على فتح هذه الشاشة بعد الآن
      await _service.scheduleFromCache();
    } catch (e) {
      debugPrint('Error in fetchPrayerTimes: $e');
      _showFromCache();
    } finally {
      isLoading.value = false;
    }
  }

  /// حفظ طريقة الحساب وتعديل الدقائق، ثم إعادة العرض والجدولة.
  Future<void> applySettings({
    required int method,
    required Map<String, int> newOffsets,
  }) async {
    final methodChanged = method != _service.method;
    await _service.saveSettings(method: method, offsets: newOffsets);
    selectedMethod.value = method;
    offsets.assignAll(newOffsets);

    if (methodChanged) {
      // الطريقة تغيّر الأوقات نفسها: يُحمَّل التقويم من جديد ثم تُعاد الجدولة
      await fetchPrayerTimes();
      return;
    }
    _showFromCache();
    await _service.scheduleFromCache();
  }

  void _showFromCache() {
    final cachedCity = _storage.getString('cached_city_name') ?? '';
    final today = _service.adjustedTimings(DateTime.now());
    if (today == null) {
      locationName.value = 'لا توجد بيانات محفوظة. يرجى الاتصال بالإنترنت';
      return;
    }
    locationName.value = cachedCity.isNotEmpty ? cachedCity : 'موقعك الحالي';
    prayerTimes.value = {
      for (final k in PrayerTimesKeys.display)
        if (today[k] != null) _arabicNames[k]!: _toArabicDigits(today[k]!),
    };
    _calculateNextPrayer(today);
  }

  void _calculateNextPrayer(Map<String, String> today) {
    final now = DateTime.now();
    for (final key in _prayerKeys) {
      final raw = today[key];
      if (raw == null) continue;
      final at = prayerDateTime(now, raw);
      if (at != null && at.isAfter(now)) {
        nextPrayerName.value = _arabicNames[key]!;
        nextPrayerTime.value = _toArabicDigits(cleanPrayerTimeString(raw));
        return;
      }
    }
    // مضت صلوات اليوم: التالي فجر الغد (من تقويم الغد إن توفر)
    final tomorrow = _service.adjustedTimings(now.add(const Duration(days: 1)));
    final fajr = tomorrow?['Fajr'] ?? today['Fajr'] ?? '';
    nextPrayerName.value = 'الفجر';
    nextPrayerTime.value = _toArabicDigits(cleanPrayerTimeString(fajr));
  }

  String _toArabicDigits(String input) {
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var temp = input;
    for (var i = 0; i < english.length; i++) {
      temp = temp.replaceAll(english[i], arabic[i]);
    }
    return temp;
  }
}

/// ترتيب عرض الأوقات في الشاشة.
class PrayerTimesKeys {
  static const List<String> display = [
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];
}
