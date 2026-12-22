import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/mutashabihat_quiz.dart';

void main() {
  late List<dynamic> surahs;
  late List<MutashabihPair> pairs;

  setUpAll(() {
    surahs = jsonDecode(File('assets/quran.json').readAsStringSync()) as List;
    pairs = [
      for (final p
          in jsonDecode(File('assets/mutashabihat.json').readAsStringSync())
              as List)
        MutashabihPair.fromJson(p as List),
    ];
  });

  String text(int s, int a) {
    final surah = surahs.firstWhere((x) => x['number'] == s);
    return (surah['ayahs'] as List).firstWhere(
          (x) => x['numberInSurah'] == a,
        )['text']
        as String;
  }

  test(
    'data file is non-empty and every pair really shares exactly its prefix',
    () {
      expect(pairs.length, greaterThan(100));
      for (final p in pairs) {
        final a = MutashabihatQuiz.words(
          text(p.s1, p.a1),
        ).map(MutashabihatQuiz.normalize).toList();
        final b = MutashabihatQuiz.words(
          text(p.s2, p.a2),
        ).map(MutashabihatQuiz.normalize).toList();
        expect(
          a.take(p.common).toList(),
          b.take(p.common).toList(),
          reason: '${p.s1}:${p.a1} vs ${p.s2}:${p.a2}',
        );
        expect(a.length, greaterThan(p.common));
        expect(b.length, greaterThan(p.common));
        expect(
          a[p.common],
          isNot(b[p.common]),
          reason: 'must diverge at word ${p.common}',
        );
      }
    },
  );

  test(
    'questions are well formed: correct and trap differ, answer matches target',
    () {
      final qs = MutashabihatQuiz.build(
        surahs,
        pairs,
        count: 30,
        random: Random(7),
      );
      expect(qs.length, 30);
      for (final q in qs) {
        expect(q.options.toSet().length, q.options.length);
        expect(q.options.length, inInclusiveRange(2, 3));
        final tw = MutashabihatQuiz.words(q.target.text);
        final prefixWords = q.prefix.split(' ').length;
        final expected = tw.skip(prefixWords).take(5).join(' ');
        expect(q.options[q.correctIndex].replaceAll(' …', ''), expected);
        // الفخ يتبع الآية الأخرى لا الآية المسؤول عنها
        final trapStart = MutashabihatQuiz.words(
          q.twin.text,
        ).skip(prefixWords).first;
        expect(q.options.any((o) => o.startsWith(trapStart)), isTrue);
      }
    },
  );

  test('same seed gives same questions', () {
    final a = MutashabihatQuiz.build(
      surahs,
      pairs,
      count: 5,
      random: Random(1),
    );
    final b = MutashabihatQuiz.build(
      surahs,
      pairs,
      count: 5,
      random: Random(1),
    );
    expect(
      a.map((q) => '${q.target.surahId}:${q.target.ayah}'),
      b.map((q) => '${q.target.surahId}:${q.target.ayah}'),
    );
  });
}
