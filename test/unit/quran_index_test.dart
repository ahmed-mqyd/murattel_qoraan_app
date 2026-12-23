import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/quran_index.dart';

void main() {
  final index = QuranIndex(
    jsonDecode(File('assets/quran.json').readAsStringSync()) as List<dynamic>,
  );

  test('عبارات يختلف رسمها العثماني عن الإملاء', () {
    const cases = {
      'إبراهيم': (2, 124),
      'يا أيها الذين آمنوا': (2, 104),
      'إسرائيل': (2, 40),
      'الليل': (3, 190),
      'النبيين': (2, 61),
      'يستحيي': (2, 26),
      'يا موسى': (2, 55),
      'القرآن': (2, 185),
      'رؤوف': (2, 143),
      'داود': (2, 251),
      'الملائكة': (2, 30),
      'شيء قدير': (2, 20),
      'وقعت الواقعة': (56, 1),
    };
    for (final c in cases.entries) {
      expect(
        index
            .search(c.key, limit: 7000)
            .any((h) => (h.surahId, h.ayah) == c.value),
        isTrue,
        reason: c.key,
      );
    }
  });

  test('اسم السورة يُطابق بلا تشكيل', () {
    for (final q in ['الواقعة', 'الواقعه', 'سورة الواقعة', 'واقع']) {
      expect(QuranIndex.matchesSurahName('الوَاقِعَة', q), isTrue, reason: q);
    }
    expect(QuranIndex.matchesSurahName('الإِخْلَاص', 'الاخلاص'), isTrue);
    expect(QuranIndex.matchesSurahName('الوَاقِعَة', 'البقرة'), isFalse);
  });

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
