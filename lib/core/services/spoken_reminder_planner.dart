import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';

/// تذكير ناطق مخطَّط له وقت محدد.
class PlannedReminder {
  const PlannedReminder({
    required this.time,
    required this.type,
    required this.variant,
  });

  final DateTime time;
  final SpokenType type;
  final SpokenVariant variant;
}

/// تخطيط التذكيرات الناطقة (دالة نقية قابلة للاختبار): يحترم الأنواع المفعّلة
/// وساعات الهدوء وأوقات الأذان، ويقتصر على [maxCount] الأقرب زمنياً حتى لا
/// يتجاوز حد الإشعارات المعلّقة (٦٤ على iOS تشاركها الأذان وغيره).
class SpokenReminderPlanner {
  const SpokenReminderPlanner._();

  /// هل [minuteOfDay] داخل ساعات الهدوء؟ يدعم المدى الذي يعبر منتصف الليل.
  static bool inQuiet(int minuteOfDay, int quietStart, int quietEnd) {
    if (quietStart == quietEnd) return false;
    if (quietStart < quietEnd) {
      return minuteOfDay >= quietStart && minuteOfDay < quietEnd;
    }
    return minuteOfDay >= quietStart || minuteOfDay < quietEnd;
  }

  /// يقتصر على [limit] تذكيرات موزعة على اليوم (٠ = الكل).
  static List<PlannedReminder> _spread(List<PlannedReminder> day, int limit) {
    if (limit <= 0 || day.length <= limit) return day;
    day.sort((a, b) => a.time.compareTo(b.time));
    return [for (var i = 0; i < limit; i++) day[i * day.length ~/ limit]];
  }

  /// يحذف ما يأتي قبل مرور [minutes] على التذكير الذي قبله.
  static List<PlannedReminder> _spaced(List<PlannedReminder> day, int minutes) {
    if (minutes <= 0) return day;
    day.sort((a, b) => a.time.compareTo(b.time));
    final out = <PlannedReminder>[];
    for (final r in day) {
      if (out.isEmpty ||
          r.time.difference(out.last.time).inMinutes >= minutes) {
        out.add(r);
      }
    }
    return out;
  }

  static List<PlannedReminder> plan({
    required DateTime now,
    required Set<String> enabledKeys,
    required int quietStart,
    required int quietEnd,
    required List<DateTime> adhanTimes,
    int days = 3,
    int maxCount = 15,
    int adhanMarginMinutes = 15,
    List<SpokenType>? types,
    int maxPerDay = 0,
    int minGapMinutes = 0,
  }) {
    final all = types ?? kSpokenTypes;
    final result = <PlannedReminder>[];
    final margin = Duration(minutes: adhanMarginMinutes);

    for (var d = 0; d < days; d++) {
      final base = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: d));
      final dayOfYear = base.difference(DateTime(base.year)).inDays;
      final isFriday = base.weekday == DateTime.friday;
      final today = <PlannedReminder>[];

      for (final type in all) {
        if (!enabledKeys.contains(type.key)) continue;
        final slots = [...type.slots, if (isFriday) ...type.fridayExtraSlots]
          ..sort();
        for (var i = 0; i < slots.length; i++) {
          final minute = slots[i];
          final at = base.add(Duration(minutes: minute));
          if (!at.isAfter(now)) continue;
          if (inQuiet(minute, quietStart, quietEnd)) continue;
          if (adhanTimes.any((a) => (a.difference(at)).abs() < margin)) {
            continue;
          }
          final variant = type.variants[(dayOfYear + i) % type.variants.length];
          today.add(PlannedReminder(time: at, type: type, variant: variant));
        }
      }
      result.addAll(_spread(_spaced(today, minGapMinutes), maxPerDay));
    }
    result.sort((a, b) => a.time.compareTo(b.time));
    return result.length > maxCount ? result.sublist(0, maxCount) : result;
  }
}
