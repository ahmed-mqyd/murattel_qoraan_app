import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/quran_index.dart';

void main() {
  final index = QuranIndex(
    jsonDecode(File('assets/quran.json').readAsStringSync()) as List<dynamic>,
  );

  test('البحث بالإملاء العادي يجد الرسم العثماني', () {
    bool has(String query, int surah, int ayah) => index
        .search(query, limit: 500)
        .any((h) => h.surahId == surah && h.ayah == ayah);
    expect(has('الصلاة', 2, 45), isTrue);
    expect(has('الخاشعين', 2, 45), isTrue);
    expect(has('الصبر', 2, 45), isTrue);
  });

  test('بحث أقصر من حرفين لا يعيد شيئاً', () {
    expect(index.search('و'), isEmpty);
  });

  test('بداية الصفحة والجزء', () {
    expect(index.firstAyah(page: 1)!.surahId, 1);
    final juz30 = index.firstAyah(juz: 30)!;
    expect([juz30.surahId, juz30.ayah], [78, 1]);
    expect(index.firstAyah(page: 605), isNull);
  });
}
