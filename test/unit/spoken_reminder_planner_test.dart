import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_planner.dart';

void main() {
  // الأربعاء ٢٠٢٦-١٢-٢٣ الساعة ٠٦:٠٠
  final now = DateTime(2026, 12, 23, 6);

  test('inQuiet handles ranges crossing midnight', () {
    expect(SpokenReminderPlanner.inQuiet(23 * 60, 22 * 60, 5 * 60), isTrue);
    expect(SpokenReminderPlanner.inQuiet(2 * 60, 22 * 60, 5 * 60), isTrue);
    expect(SpokenReminderPlanner.inQuiet(12 * 60, 22 * 60, 5 * 60), isFalse);
  });

  test('only enabled types are planned', () {
    final p = SpokenReminderPlanner.plan(
      now: now,
      enabledKeys: {'rizq'},
      quietStart: 22 * 60,
      quietEnd: 5 * 60,
      adhanTimes: const [],
      days: 2,
    );
    expect(p.every((e) => e.type.key == 'rizq'), isTrue);
    expect(p.length, 2); // ٦:٣٠ في اليومين
  });

  test('skips quiet hours, past times, and times near adhan', () {
    final p = SpokenReminderPlanner.plan(
      now: now,
      enabledKeys: {'istighfar'}, // 7:30, 16:30, 21:30
      quietStart: 21 * 60,
      quietEnd: 5 * 60,
      adhanTimes: [DateTime(2026, 12, 23, 7, 20)],
      days: 1,
    );
    // 7:30 قريب من الأذان، 21:30 ساعة هدوء → يبقى 16:30 فقط
    expect(p.map((e) => e.time.hour).toList(), [16]);
  });

  test('result is sorted and capped', () {
    final p = SpokenReminderPlanner.plan(
      now: now,
      enabledKeys: {
        'dhikr',
        'salah_nabi',
        'istighfar',
        'tasbih',
        'hifz',
        'rizq',
      },
      quietStart: 22 * 60,
      quietEnd: 5 * 60,
      adhanTimes: const [],
      days: 3,
      maxCount: 10,
    );
    expect(p.length, 10);
    for (var i = 1; i < p.length; i++) {
      expect(p[i].time.isBefore(p[i - 1].time), isFalse);
    }
  });

  test('Friday adds extra salah-on-nabi reminders', () {
    final friday = DateTime(2026, 12, 25, 0, 1); // الجمعة
    final p = SpokenReminderPlanner.plan(
      now: friday,
      enabledKeys: {'salah_nabi'},
      quietStart: 22 * 60,
      quietEnd: 5 * 60,
      adhanTimes: const [],
      days: 1,
      maxCount: 50,
    );
    expect(p.length, 7); // 3 عادية + 4 إضافية
  });

  test('حد التذكيرات اليومي يوزّعها على اليوم', () {
    final all = SpokenReminderPlanner.plan(
      now: DateTime(2026, 1, 1),
      enabledKeys: {for (final t in kSpokenTypes) t.key},
      quietStart: 0,
      quietEnd: 0,
      adhanTimes: const [],
      days: 1,
      maxCount: 100,
    );
    final two = SpokenReminderPlanner.plan(
      now: DateTime(2026, 1, 1),
      enabledKeys: {for (final t in kSpokenTypes) t.key},
      quietStart: 0,
      quietEnd: 0,
      adhanTimes: const [],
      days: 1,
      maxPerDay: 2,
    );
    expect(all.length, greaterThan(2));
    expect(two.map((r) => r.time), [all.first.time, all[all.length ~/ 2].time]);
  });
}
