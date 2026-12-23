import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/services/ramadan.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

/// طريقة حساب المواقيت (معرّفات واجهة aladhan.com).
class PrayerMethod {
  const PrayerMethod(this.id, this.name);
  final int id;
  final String name;
}

const List<PrayerMethod> kPrayerMethods = [
  PrayerMethod(4, 'أم القرى — مكة المكرمة'),
  PrayerMethod(5, 'الهيئة المصرية العامة للمساحة'),
  PrayerMethod(3, 'رابطة العالم الإسلامي'),
  PrayerMethod(8, 'منطقة الخليج'),
  PrayerMethod(9, 'الكويت'),
  PrayerMethod(10, 'قطر'),
  PrayerMethod(1, 'جامعة العلوم الإسلامية — كراتشي'),
  PrayerMethod(2, 'أمريكا الشمالية (ISNA)'),
  PrayerMethod(13, 'رئاسة الشؤون الدينية — تركيا'),
];

/// مفاتيح أوقات الصلاة بترتيب العرض.
const List<String> kPrayerApiKeys = [
  'Fajr',
  'Sunrise',
  'Dhuhr',
  'Asr',
  'Maghrib',
  'Isha',
];

/// تقويم المواقيت: يحمّل شهراً كاملاً ويخزّنه، ويجدول أذان الأيام القادمة
/// بوقت كل يوم الفعلي. فلا يتأخر الأذان أو يتقدّم عن الموعد المحلي مع مرور
/// الأيام، ولا يعتمد على فتح شاشة المواقيت.
class PrayerTimesService {
  PrayerTimesService(this._storage);

  static const String _calendarKey = 'prayer_calendar_v2';
  static const String _methodKey = 'prayer_method';
  static const String _offsetsKey = 'prayer_offsets';

  /// عدد الأيام المجدولة مسبقاً (٥ صلوات × ٧ = ٣٥ إشعاراً، تحت حد iOS).
  static const int scheduleDays = 7;

  final AppStorage _storage;

  static final DateFormat _dayKey = DateFormat('dd-MM-yyyy');

  // ───────────── الإعدادات ─────────────

  int get method => _storage.getInt(_methodKey) ?? 4;

  Map<String, int> get offsets {
    final raw = _storage.getString(_offsetsKey);
    if (raw == null) return {};
    try {
      return Map<String, int>.from(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveSettings({
    required int method,
    required Map<String, int> offsets,
  }) async {
    await _storage.setInt(_methodKey, method);
    await _storage.setString(_offsetsKey, jsonEncode(offsets));
  }

  // ───────────── التقويم ─────────────

  Map<String, dynamic>? _readCalendar() {
    final raw = _storage.getString(_calendarKey);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  /// أوقات يوم [day] كما جاءت من الخدمة (دون تعديلك اليدوي).
  Map<String, String>? rawTimings(DateTime day) {
    final days = _readCalendar()?['days'];
    if (days is! Map) return null;
    final t = days[_dayKey.format(day)];
    if (t is! Map) return null;
    return Map<String, String>.from(t);
  }

  /// أوقات يوم [day] بعد تطبيق تعديل الدقائق الذي ضبطه المستخدم.
  Map<String, String>? adjustedTimings(DateTime day) {
    final raw = rawTimings(day);
    if (raw == null) return null;
    final off = offsets;
    return {
      for (final e in raw.entries)
        e.key: addMinutesToTime(e.value, off[e.key] ?? 0),
    };
  }

  bool _covers(Map<String, dynamic>? cal, double lat, double lng, int days) {
    if (cal == null) return false;
    if (cal['method'] != method) return false;
    final cLat = (cal['lat'] as num?)?.toDouble();
    final cLng = (cal['lng'] as num?)?.toDouble();
    if (cLat == null || cLng == null) return false;
    if ((cLat - lat).abs() > 0.05 || (cLng - lng).abs() > 0.05) return false;
    final d = cal['days'];
    if (d is! Map) return false;
    final today = DateTime.now();
    for (var i = 0; i < days; i++) {
      final key = _dayKey.format(today.add(Duration(days: i)));
      if (!d.containsKey(key)) return false;
    }
    return true;
  }

  /// يتأكد أن التقويم المخزّن يغطي الأيام القادمة، وإلا يحمّله من الإنترنت.
  /// يعيد true إن توفرت أوقات اليوم الحالي بعد العملية.
  Future<bool> ensureCalendar({
    required double latitude,
    required double longitude,
    bool force = false,
    int days = scheduleDays + 1,
  }) async {
    final cached = _readCalendar();
    if (!force && _covers(cached, latitude, longitude, days)) return true;

    final now = DateTime.now();
    final months = <DateTime>{DateTime(now.year, now.month)};
    final end = now.add(Duration(days: days));
    months.add(DateTime(end.year, end.month));

    final merged = <String, dynamic>{};
    try {
      for (final month in months) {
        final url = Uri.parse(
          'https://api.aladhan.com/v1/calendar/${month.year}/${month.month}'
          '?latitude=$latitude&longitude=$longitude&method=$method',
        );
        final response = await http
            .get(url)
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) continue;
        final data = jsonDecode(response.body)['data'] as List;
        for (final entry in data) {
          final date = entry['date']['gregorian']['date'] as String;
          final timings = Map<String, dynamic>.from(entry['timings']);
          merged[date] = {
            for (final k in kPrayerApiKeys)
              if (timings[k] != null) k: cleanPrayerTimeString(timings[k]),
          };
        }
      }
    } catch (e) {
      debugPrint('PrayerTimesService: فشل تحميل التقويم: $e');
    }

    if (merged.isEmpty) return rawTimings(now) != null;

    // نحتفظ بالأيام من اليوم فصاعداً فقط
    final today = DateTime(now.year, now.month, now.day);
    final keep = <String, dynamic>{};
    merged.forEach((k, v) {
      try {
        if (!_dayKey.parse(k).isBefore(today)) keep[k] = v;
      } catch (_) {}
    });
    await _storage.setString(
      _calendarKey,
      jsonEncode({
        'method': method,
        'lat': latitude,
        'lng': longitude,
        'days': keep,
      }),
    );
    return rawTimings(now) != null;
  }

  // ───────────── الجدولة ─────────────

  /// يجدول أذان الأيام القادمة من التقويم المخزّن.
  Future<void> scheduleFromCache() async {
    final now = DateTime.now();
    final list = <ScheduledPrayerDay>[];
    for (var i = 0; i < scheduleDays; i++) {
      final day = now.add(Duration(days: i));
      final t = adjustedTimings(day);
      if (t != null) list.add(ScheduledPrayerDay(day, t));
    }
    if (list.isEmpty) return;
    await NotificationServices.scheduleAdhan(list);
    await NotificationServices.scheduleSuhoor(_suhoorTimes(list, now));
  }

  /// مواعيد تذكير السحور في أيام رمضان القادمة (فارغة إن كان متوقفاً).
  List<DateTime> _suhoorTimes(List<ScheduledPrayerDay> days, DateTime now) {
    final minutes = _storage.getInt('suhoor_minutes') ?? 0;
    if (minutes <= 0) return const [];
    final offset = _storage.getInt(kHijriOffsetKey) ?? 0;
    final out = <DateTime>[];
    for (final d in days) {
      if (ramadanDay(d.date, offset: offset) == null) continue;
      final raw = d.timings['Fajr'];
      final fajr = raw == null ? null : prayerDateTime(d.date, raw);
      if (fajr == null) continue;
      final at = fajr.subtract(Duration(minutes: minutes));
      if (at.isAfter(now)) out.add(at);
    }
    return out;
  }

  /// عند فتح التطبيق/الرجوع إليه: يحدّث التقويم إن لزم ويعيد الجدولة،
  /// بإحداثيات محفوظة سابقاً (دون طلب GPS).
  Future<void> refreshAndSchedule() async {
    final lat = _storage.getDouble('cached_latitude');
    final lng = _storage.getDouble('cached_longitude');
    if (lat == null || lng == null) return;
    await ensureCalendar(latitude: lat, longitude: lng);
    await scheduleFromCache();
  }
}
