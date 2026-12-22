import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';

void main() {
  final surahs = [
    {
      'number': 1,
      'ayahs': [
        {'numberInSurah': 1, 'page': 1},
        {'numberInSurah': 2, 'page': 1},
      ],
    },
    {
      'number': 2,
      'ayahs': [
        {'numberInSurah': 1, 'page': 2},
        {'numberInSurah': 2, 'page': 2},
        {'numberInSurah': 3, 'page': 3},
      ],
    },
  ];

  String keys(List refs) =>
      refs.map((r) => '${r.surahId}:${r.ayahInSurah}').join(',');

  test('single page returns only its ayahs in order', () {
    expect(keys(ayahsInPageRange(surahs, 2, 2)), '2:1,2:2');
  });

  test('range crosses surahs and is inclusive', () {
    expect(keys(ayahsInPageRange(surahs, 1, 3)), '1:1,1:2,2:1,2:2,2:3');
  });

  test('reversed or out-of-range pages are corrected', () {
    expect(keys(ayahsInPageRange(surahs, 3, 2)), '2:1,2:2,2:3');
    expect(keys(ayahsInPageRange(surahs, 0, 1)), '1:1,1:2');
  });
}
