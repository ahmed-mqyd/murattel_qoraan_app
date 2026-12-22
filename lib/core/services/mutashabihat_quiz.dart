import 'dart:math';

import 'package:murattel_qoraan_app/core/models/surah_meta.dart';

/// زوج آيتين متشابهتين في بدايتهما: [common] كلمات مشتركة ثم تفترقان.
/// يُولَّد من نص المصحف نفسه بـ `tools/build_mutashabihat.py`.
class MutashabihPair {
  const MutashabihPair(this.s1, this.a1, this.s2, this.a2, this.common);

  factory MutashabihPair.fromJson(List<dynamic> j) => MutashabihPair(
    j[0] as int,
    j[1] as int,
    j[2] as int,
    j[3] as int,
    j[4] as int,
  );

  final int s1;
  final int a1;
  final int s2;
  final int a2;
  final int common;
}

/// آية بمرجعها ونصها.
class QuizAyah {
  const QuizAyah(this.surahId, this.ayah, this.text);
  final int surahId;
  final int ayah;
  final String text;

  String get surahName => SurahMetas.byId(surahId).arabicName;
}

/// سؤال: بداية آية مشتركة، والمطلوب تكملتها الصحيحة في سورة معيّنة.
class MutashabihQuestion {
  const MutashabihQuestion({
    required this.target,
    required this.twin,
    required this.prefix,
    required this.options,
    required this.correctIndex,
  });

  final QuizAyah target; // الآية التي في السؤال
  final QuizAyah twin; // الآية المتشابهة (الفخ)
  final String prefix; // الكلمات المشتركة المعروضة
  final List<String> options; // تكملات مقترحة
  final int correctIndex;
}

class MutashabihatQuiz {
  const MutashabihatQuiz._();

  static final RegExp _marks = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\uFEFF]',
  );

  /// يطابق `norm` في السكربت: إزالة التشكيل وتوحيد الألف والياء والتاء.
  static String normalize(String word) => word
      .replaceAll(_marks, '')
      .replaceAll(RegExp('[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');

  /// كلمات الآية بنصها الأصلي (مع التشكيل)، دون ما يفرغ بعد إزالة التشكيل.
  static List<String> words(String text) => text
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll('\uFEFF', ''))
      .where((w) => normalize(w).isNotEmpty)
      .toList();

  static const int _maxOptionWords = 5;

  static String _continuation(List<String> w, int from) {
    final rest = w.sublist(from);
    final shown = rest.take(_maxOptionWords).join(' ');
    return rest.length > _maxOptionWords ? '$shown …' : shown;
  }

  /// يبني حتى [count] سؤالاً. [surahs] هي محتوى `assets/quran.json`.
  static List<MutashabihQuestion> build(
    List<dynamic> surahs,
    List<MutashabihPair> pairs, {
    int count = 10,
    Random? random,
  }) {
    final rnd = random ?? Random();

    QuizAyah? find(int s, int a) {
      for (final surah in surahs) {
        if (surah['number'] != s) continue;
        for (final ayah in surah['ayahs'] as List) {
          if (ayah['numberInSurah'] == a) {
            return QuizAyah(s, a, ayah['text'] as String);
          }
        }
      }
      return null;
    }

    final order = List<int>.generate(pairs.length, (i) => i)..shuffle(rnd);
    final questions = <MutashabihQuestion>[];

    for (final i in order) {
      if (questions.length >= count) break;
      final p = pairs[i];
      final first = find(p.s1, p.a1);
      final second = find(p.s2, p.a2);
      if (first == null || second == null) continue;

      final swap = rnd.nextBool();
      final target = swap ? second : first;
      final twin = swap ? first : second;
      final tw = words(target.text);
      final ow = words(twin.text);
      if (tw.length <= p.common || ow.length <= p.common) continue;

      final correct = _continuation(tw, p.common);
      final trap = _continuation(ow, p.common);
      if (correct == trap) continue;

      // مشتّت ثالث من زوج آخر
      String? other;
      for (final j in order) {
        if (j == i) continue;
        final q = pairs[j];
        final a = find(q.s1, q.a1);
        if (a == null) continue;
        final aw = words(a.text);
        if (aw.length <= q.common) continue;
        final cand = _continuation(aw, q.common);
        if (cand != correct && cand != trap) {
          other = cand;
          break;
        }
      }

      final options = <String>[correct, trap, ?other]..shuffle(rnd);
      questions.add(
        MutashabihQuestion(
          target: target,
          twin: twin,
          prefix: tw.take(p.common).join(' '),
          options: options,
          correctIndex: options.indexOf(correct),
        ),
      );
    }
    return questions;
  }
}
