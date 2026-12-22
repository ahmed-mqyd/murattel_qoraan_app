import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/data/daily_ayah_data.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/daily_ayah_service.dart';

void main() {
  test('every curated ayah reference is valid for its surah', () {
    for (final r in kDailyAyahs) {
      expect(r.surahId, inInclusiveRange(1, 114));
      expect(
        r.ayah,
        inInclusiveRange(1, SurahMetas.byId(r.surahId).verseCount),
        reason: '${r.surahId}:${r.ayah}',
      );
    }
  });

  test('no duplicate references', () {
    final keys = kDailyAyahs.map((r) => '${r.surahId}:${r.ayah}').toSet();
    expect(keys.length, kDailyAyahs.length);
  });

  test('same day gives same ayah, next day gives a different one', () {
    final a = DailyAyahService.forDate(DateTime(2026, 12, 20, 6));
    final b = DailyAyahService.forDate(DateTime(2026, 12, 20, 23));
    final c = DailyAyahService.forDate(DateTime(2026, 12, 21));
    expect('${a.surahId}:${a.ayah}', '${b.surahId}:${b.ayah}');
    expect('${a.surahId}:${a.ayah}', isNot('${c.surahId}:${c.ayah}'));
  });

  test('cycle covers the whole list', () {
    final seen = <String>{};
    for (var i = 0; i < kDailyAyahs.length; i++) {
      final r = DailyAyahService.forDate(
        DateTime(2026, 1, 1).add(Duration(days: i)),
      );
      seen.add('${r.surahId}:${r.ayah}');
    }
    expect(seen.length, kDailyAyahs.length);
  });

  test('parseTafsir reads data.text and ignores empty', () {
    expect(
      DailyAyahService.parseTafsir({
        'data': {'text': ' شرح '},
      }),
      'شرح',
    );
    expect(
      DailyAyahService.parseTafsir({
        'data': {'text': ''},
      }),
      isNull,
    );
    expect(DailyAyahService.parseTafsir({}), isNull);
  });
}
