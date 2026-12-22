import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/recitation_evaluator.dart';

void main() {
  // الإخلاص ١–٣ بالتشكيل كما يعرضها المصحف
  const target = ['قُلْ', 'هُوَ', 'اللَّهُ', 'أَحَدٌ', 'اللَّهُ', 'الصَّمَدُ'];

  List<WordStatus> statuses(RecitationResult r) =>
      r.words.map((w) => w.status).toList();

  test('perfect recitation scores 100 with no errors', () {
    final r = RecitationEvaluator.evaluate(target, 'قل هو الله احد الله الصمد');
    expect(r.score, 100);
    expect(r.wrongCount + r.missedCount, 0);
    expect(r.extras, isEmpty);
  });

  test('a skipped word is "missed", not "wrong"', () {
    final r = RecitationEvaluator.evaluate(target, 'قل هو الله الله الصمد');
    expect(r.words[3].status, WordStatus.missed);
    expect(r.missedCount, 1);
    expect(r.wrongCount, 0);
    expect(r.score, closeTo(83, 1));
  });

  test('a replaced word is "wrong" and remembers what was heard', () {
    final r = RecitationEvaluator.evaluate(
      target,
      'قل هو الله واحد الله الصمد',
    );
    // «واحد» قريبة من «أحد» لكن دون العتبة؟ إن طابقت فالحالة صحيحة وإلا مبدّلة
    final w = r.words[3];
    expect([WordStatus.correct, WordStatus.wrong], contains(w.status));

    final r2 = RecitationEvaluator.evaluate(
      target,
      'قل هو الله كتاب الله الصمد',
    );
    expect(r2.words[3].status, WordStatus.wrong);
    expect(r2.words[3].heard, 'كتاب');
    expect(r2.wrongCount, 1);
  });

  test('extra spoken words are reported separately', () {
    final r = RecitationEvaluator.evaluate(
      target,
      'قل هو الله احد صدق الله الصمد',
    );
    expect(r.extras, ['صدق']);
    expect(r.score, 100);
  });

  test('stopping early gives trailing missed count', () {
    final r = RecitationEvaluator.evaluate(target, 'قل هو الله');
    expect(statuses(r).sublist(3), everyElement(WordStatus.missed));
    expect(r.trailingMissed, 3);
    expect(r.score, 50);
  });

  test('isti3atha and basmala are not counted against the reciter', () {
    final r = RecitationEvaluator.evaluate(
      target,
      'اعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم قل هو الله احد الله الصمد',
    );
    expect(r.score, 100);
    expect(r.extras, isEmpty);
  });

  test('empty recitation misses everything', () {
    final r = RecitationEvaluator.evaluate(target, '');
    expect(r.missedCount, target.length);
    expect(r.score, 0);
  });

  test('empty target does not crash', () {
    final r = RecitationEvaluator.evaluate(const [], 'قل هو الله');
    expect(r.score, 0);
    expect(r.words, isEmpty);
  });

  test('ayah and word position are attached when provided', () {
    final r = RecitationEvaluator.evaluate(
      target,
      'قل هو الله الله الصمد',
      ayahOfWord: const [1, 1, 1, 1, 2, 2],
      wordInAyah: const [1, 2, 3, 4, 1, 2],
    );
    final missed = r.words.firstWhere((w) => w.status == WordStatus.missed);
    expect(missed.ayah, 1);
    expect(missed.wordInAyah, 4);
  });

  test('ayah info is null when not provided', () {
    final r = RecitationEvaluator.evaluate(target, 'قل');
    expect(r.words.first.ayah, isNull);
  });
}
