import 'dart:convert';

import '../routes/app_routes.dart';
import '../storage/app_storage.dart';
import '../utils/prayer_time_utils.dart';

/// اسم الصلاة القادمة ووقتها.
typedef NextPrayer = ({String name, DateTime time});

/// ما تعرضه الرئيسية بحسب الوقت واستعمال المستخدم (دوال محلية بلا شبكة).
class HomeInsights {
  HomeInsights._();

  static const String _usageKey = 'shortcut_usage';

  static const Map<String, String> _prayerNames = {
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  /// المسارات التي يمكن أن تظهر في «اختصاراتي»؛ الأربعة الأولى هي الافتراضية.
  static const List<String> shortcutRoutes = [
    Routes.prayerTimes,
    Routes.qibla,
    Routes.dhikrCompanion,
    Routes.tasbeeh,
    Routes.hifzReview,
    Routes.hifzPractice,
    Routes.azkarLibrary,
    Routes.pageRecitation,
    Routes.tajweed,
    Routes.downloads,
  ];

  /// [today] و[tomorrow] أوقات بصيغة "HH:mm"؛ يعيد null إن لم تتوفر.
  static NextPrayer? nextPrayer(
    DateTime now,
    Map<String, String>? today,
    Map<String, String>? tomorrow,
  ) {
    for (final (day, timings) in [
      (now, today),
      (DateTime(now.year, now.month, now.day + 1), tomorrow),
    ]) {
      if (timings == null) continue;
      for (final entry in _prayerNames.entries) {
        final raw = timings[entry.key];
        final time = raw == null ? null : prayerDateTime(day, raw);
        if (time != null && time.isAfter(now)) {
          return (name: entry.value, time: time);
        }
      }
    }
    return null;
  }

  static Map<String, int> usage(AppStorage storage) {
    try {
      return Map<String, int>.from(
        jsonDecode(storage.getString(_usageKey) ?? '{}') as Map,
      );
    } on FormatException {
      return {};
    }
  }

  static Future<void> recordVisit(AppStorage storage, String route) async {
    if (!shortcutRoutes.contains(route)) return;
    final counts = usage(storage);
    counts[route] = (counts[route] ?? 0) + 1;
    await storage.setString(_usageKey, jsonEncode(counts));
  }

  /// الأكثر استعمالاً أولاً، والتعادل بترتيب [shortcutRoutes].
  static List<String> topShortcuts(Map<String, int> counts, [int limit = 4]) {
    final routes = [...shortcutRoutes]
      ..sort((a, b) {
        final byUse = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        return byUse != 0
            ? byUse
            : shortcutRoutes.indexOf(a).compareTo(shortcutRoutes.indexOf(b));
      });
    return routes.take(limit).toList();
  }
}
