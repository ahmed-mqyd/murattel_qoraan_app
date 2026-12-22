import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/services/hifz_progress.dart';
import 'package:murattel_qoraan_app/core/services/next_ayah_quiz.dart';

HifzReviewItem item(int s, int a, int b) => HifzReviewItem(
  surahId: s,
  startAyah: a,
  endAyah: b,
  dueDate: DateTime(2026, 1, 1),
);

void main() {
  test('overlapping ranges are counted once, per surah', () {
    final p = HifzProgress.bySurah([
      item(112, 1, 3),
      item(112, 3, 4),
      item(1, 1, 7),
    ]);
    expect(p.map((e) => e.surahId).toList(), [1, 112]);
    expect(p[0].memorized, 7);
    expect(p[0].isComplete, isTrue);
    expect(p[1].memorized, 4); // ١-٤ بلا تكرار الآية ٣
    expect(p[1].total, 4);
  });

  test('range beyond the surah length is clamped', () {
    final p = HifzProgress.bySurah([item(112, 1, 99)]);
    expect(p.single.memorized, 4);
  });

  final ayahs = List.generate(10, (i) => 'آية رقم $i');

  test('quiz answer is always the next ayah, options unique', () {
    final qs = NextAyahQuiz.build(ayahs, count: 6, random: Random(7));
    expect(qs.length, 6);
    for (final q in qs) {
      final i = q.promptNumber - 1;
      expect(q.options[q.correctIndex], ayahs[i + 1]);
      expect(q.options.toSet().length, q.options.length);
      expect(q.options.length, 4);
    }
  });

  test('too-short surah yields no questions', () {
    expect(NextAyahQuiz.build(['أ', 'ب', 'ج', 'د']), isEmpty);
  });
}
