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

      for (final type in all) {
        if (!enabledKeys.contains(type.key)) continue;
        final slots = [...type.slots, if (isFriday) ...type.fridayExtraSlots]
          ..sort();
        for (var i = 0; i < slots.length; i++) {
          final minute = slots[i];
          final at = base.add(Duration(minutes: minute));
          if (!at.isAfter(now)) continue;
          if (inQuiet(minute, quietStart, quietEnd)) continue;
          if (adhanTimes.any((a) => (a.difference(at)).abs() < margin))
            continue;
          final variant = type.variants[(dayOfYear + i) % type.variants.length];
          result.add(PlannedReminder(time: at, type: type, variant: variant));
        }
      }
    }
    result.sort((a, b) => a.time.compareTo(b.time));
    return result.length > maxCount ? result.sublist(0, maxCount) : result;
  }
}
