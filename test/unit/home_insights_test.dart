import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/home_insights.dart';

void main() {
  const day = {
    'Fajr': '05:00',
    'Sunrise': '06:20',
    'Dhuhr': '12:00',
    'Asr': '15:00',
    'Maghrib': '17:30',
    'Isha': '19:00',
  };

  test('الصلاة القادمة تتجاوز الشروق وتنتقل للغد', () {
    final morning = HomeInsights.nextPrayer(DateTime(2026, 1, 1, 6), day, day)!;
    expect(morning.name, 'الظهر');

    final night = HomeInsights.nextPrayer(DateTime(2026, 1, 1, 23), day, day)!;
    expect(night.name, 'الفجر');
    expect(night.time, DateTime(2026, 1, 2, 5));
  });

  test('بلا أوقات محفوظة لا يُعرض شيء', () {
    expect(HomeInsights.nextPrayer(DateTime(2026), null, null), isNull);
  });

  test('الاختصارات: الافتراضية ثم الأكثر استعمالاً', () {
    expect(HomeInsights.topShortcuts({}), [
      Routes.prayerTimes,
      Routes.qibla,
      Routes.dhikrCompanion,
      Routes.tasbeeh,
    ]);
    expect(
      HomeInsights.topShortcuts({Routes.hifzReview: 5}).first,
      Routes.hifzReview,
    );
  });
}
