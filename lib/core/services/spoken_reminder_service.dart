import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/notification_services/notification_services.dart';
import 'package:murattel_qoraan_app/core/services/prayer_times_service.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_planner.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

/// إعدادات التذكيرات الناطقة (في AppStorage) وإعادة جدولتها.
class SpokenReminderService {
  SpokenReminderService(this._storage);

  final AppStorage _storage;

  static const String _quietStartKey = 'spoken_quiet_start';
  static const String _quietEndKey = 'spoken_quiet_end';

  /// الأنواع مغلقة افتراضياً؛ المستخدم هو من يفعّلها.
  bool isEnabled(String key) =>
      _storage.getBool('spoken_${key}_enabled') ?? false;

  Future<void> setEnabled(String key, bool value) =>
      _storage.setBool('spoken_${key}_enabled', value);

  int get quietStart => _storage.getInt(_quietStartKey) ?? 22 * 60;
  int get quietEnd => _storage.getInt(_quietEndKey) ?? 5 * 60;

  Future<void> setQuiet(int start, int end) async {
    await _storage.setInt(_quietStartKey, start);
    await _storage.setInt(_quietEndKey, end);
  }

  /// أقصى عدد تذكيرات في اليوم (٠ = بلا حد). الافتراضي ثلاثة حتى لا تُزعج.
  int get maxPerDay => _storage.getInt('spoken_max_per_day') ?? 3;

  Future<void> setMaxPerDay(int value) =>
      _storage.setInt('spoken_max_per_day', value);

  Set<String> get enabledKeys => {
    for (final t in kSpokenTypes)
      if (isEnabled(t.key)) t.key,
  };

  /// يعيد بناء الجدولة: يلغي القديم ويجدول القادم بحسب الإعدادات.
  Future<void> reschedule() async {
    final now = DateTime.now();
    final prayers = PrayerTimesService(_storage);
    final adhan = <DateTime>[];
    for (var i = 0; i < 4; i++) {
      final day = now.add(Duration(days: i));
      final t = prayers.adjustedTimings(day);
      if (t == null) continue;
      for (final key in const ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
        final raw = t[key];
        final at = raw == null ? null : prayerDateTime(day, raw);
        if (at != null) adhan.add(at);
      }
    }

    final planned = SpokenReminderPlanner.plan(
      now: now,
      enabledKeys: enabledKeys,
      quietStart: quietStart,
      quietEnd: quietEnd,
      adhanTimes: adhan,
      maxPerDay: maxPerDay,
      // لا يتتابع تذكيران في أقل من ساعتين
      minGapMinutes: 120,
    );
    await NotificationServices.scheduleSpoken(planned);
  }
}
