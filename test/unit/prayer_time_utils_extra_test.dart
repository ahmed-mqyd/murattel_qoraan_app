import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/utils/prayer_time_utils.dart';

void main() {
  test('addMinutesToTime shifts and wraps around midnight', () {
    expect(addMinutesToTime('04:32', 5), '04:37');
    expect(addMinutesToTime('04:32 (EET)', -5), '04:27');
    expect(addMinutesToTime('23:58', 5), '00:03');
    expect(addMinutesToTime('00:02', -5), '23:57');
    expect(addMinutesToTime('bad', 5), 'bad');
  });

  test('prayerDateTime builds the local date-time', () {
    final d = prayerDateTime(DateTime(2026, 12, 19), '17:05 (+03)');
    expect(d, DateTime(2026, 12, 19, 17, 5));
    expect(prayerDateTime(DateTime(2026, 12, 19), 'x'), isNull);
  });
}
