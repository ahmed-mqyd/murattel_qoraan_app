import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/page_matcher.dart';

void main() {
  final raw = jsonDecode(File('assets/quran.json').readAsStringSync());
  final surahs = raw is Map ? raw['data']['surahs'] as List : raw as List;
  final matcher = PageMatcher(surahs);

  // ناتج Tesseract الفعلي (مشوَّه) من صور هاتف لصفحات مطبوعة
  for (final page in [186, 218, 260]) {
    test('يتعرّف على صفحة $page من صورة حقيقية', () {
      final text = File('test/fixtures/ocr_page_$page.txt').readAsStringSync();
      expect(matcher.match(text)?.page, page);
    });
  }

  test('لا يخمّن من نص ليس من المصحف', () {
    expect(matcher.match('هذه فاتورة شراء من المتجر بتاريخ اليوم'), isNull);
    expect(matcher.match(''), isNull);
  });
}
