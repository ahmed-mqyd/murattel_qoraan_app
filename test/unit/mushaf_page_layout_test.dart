import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';

void main() {
  final surahs =
      jsonDecode(File('assets/quran.json').readAsStringSync()) as List<dynamic>;

  test('كل آيات المصحف موزعة على ٦٠٤ صفحات بلا نقص', () {
    var total = 0;
    for (var p = 1; p <= 604; p++) {
      final blocks = buildMushafPage(surahs, p).blocks;
      expect(blocks, isNotEmpty, reason: 'صفحة $p');
      total += blocks.fold(0, (n, b) => n + b.ayahs.length);
    }
    expect(total, 6236);
  });

  test('صفحة ٢٣٦: يوسف ٥ إلى ١٤ في الجزء ١٢', () {
    final page = buildMushafPage(surahs, 236);
    final ayahs = page.blocks.single.ayahs;
    expect(page.juz, 12);
    expect(page.blocks.single.startsSurah, isFalse);
    expect([ayahs.first.ayah, ayahs.last.ayah], [5, 14]);
  });

  test('البسملة تُفصل عن الآية الأولى، ولا بسملة للتوبة والفاتحة', () {
    final baqarah = buildMushafPage(surahs, 2).blocks.single;
    expect(baqarah.startsSurah, isTrue);
    expect(baqarah.basmala!.split(' '), hasLength(4));
    expect(baqarah.ayahs.first.text.split(' '), hasLength(1));
    expect(buildMushafPage(surahs, 1).blocks.single.basmala, isNull);
    expect(buildMushafPage(surahs, 187).blocks.single.basmala, isNull);
    // صفحة تضم ثلاث سور
    final last = buildMushafPage(surahs, 604).blocks;
    expect(last.map((b) => b.surahId), [112, 113, 114]);
    expect(last.every((b) => b.basmala != null), isTrue);
  });

  test('الأرقام العربية', () => expect(arabicDigits(236), '٢٣٦'));
}
