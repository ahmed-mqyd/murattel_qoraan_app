import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/ramadan.dart';

void main() {
  test('أول رمضان بالحساب لا يبتعد عن المعلن بأكثر من يوم', () {
    for (final announced in [
      DateTime(2024, 3, 11),
      DateTime(2025, 3, 1),
      DateTime(2026, 2, 18),
    ]) {
      final near = [
        for (var o = -1; o <= 1; o++) ramadanDay(announced, offset: o),
      ];
      expect(near, contains(1), reason: '$announced');
    }
  });

  test('خارج رمضان والعد التنازلي له', () {
    final date = DateTime(2026, 12, 23);
    expect(ramadanDay(date), isNull);
    final days = daysUntilRamadan(date);
    expect(days, inInclusiveRange(40, 55));
    expect(ramadanDay(date.add(Duration(days: days))), 1);
  });

  test('ورد اليوم يغطي المصحف كاملاً لكل عدد ختمات', () {
    for (final k in [1, 2, 3]) {
      final all = [for (var d = 1; d <= 30; d++) ...wirdJuz(d, k)];
      expect(all.length, 30 * k);
      expect(all.toSet().length, 30);
    }
    expect(wirdJuz(2, 2), [3, 4]);
  });

  test('صفحات بداية الأجزاء تطابق بيانات المصحف', () {
    final surahs =
        jsonDecode(File('assets/quran.json').readAsStringSync()) as Object;
    final list = surahs is Map
        ? surahs['data']['surahs'] as List
        : surahs as List;
    final first = <int, int>{};
    for (final s in list) {
      for (final a in s['ayahs'] as List) {
        final juz = a['juz'] as int;
        final page = a['page'] as int;
        if (page < (first[juz] ?? 999)) first[juz] = page;
      }
    }
    for (var juz = 1; juz <= 30; juz++) {
      // الجزء قد يبدأ في منتصف صفحة، فيُقبل فرق صفحة واحدة
      expect(
        (kJuzStartPages[juz - 1] - first[juz]!).abs(),
        lessThanOrEqualTo(1),
        reason: 'juz $juz',
      );
    }
  });

  test('اللحظة القادمة: إمساك ثم إفطار ثم إمساك الغد', () {
    final fajr = DateTime(2027, 2, 10, 5);
    final maghrib = DateTime(2027, 2, 10, 18);
    final next = DateTime(2027, 2, 11, 5);
    String? at(int hour) => nextRamadanMoment(
      DateTime(2027, 2, 10, hour),
      fajr: fajr,
      maghrib: maghrib,
      tomorrowFajr: next,
    )?.label;
    expect(at(3), 'الإمساك');
    expect(at(12), 'الإفطار');
    expect(at(20), 'الإمساك');
  });
}
