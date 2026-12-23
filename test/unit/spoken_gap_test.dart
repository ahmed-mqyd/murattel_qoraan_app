import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_planner.dart';

void main() {
  test('لا يتجاوز ثلاثة تذكيرات في اليوم، وبينها ساعتان على الأقل', () {
    final planned = SpokenReminderPlanner.plan(
      now: DateTime(2026, 12, 23),
      enabledKeys: {for (final t in kSpokenTypes) t.key},
      quietStart: 22 * 60,
      quietEnd: 5 * 60,
      adhanTimes: const [],
      days: 1,
      maxPerDay: 3,
      minGapMinutes: 120,
    );
    expect(planned.length, 3);
    for (var i = 1; i < planned.length; i++) {
      expect(
        planned[i].time.difference(planned[i - 1].time).inMinutes,
        greaterThanOrEqualTo(120),
      );
    }
  });
}
