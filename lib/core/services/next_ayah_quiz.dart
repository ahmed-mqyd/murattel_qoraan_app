import 'dart:math';

/// سؤال «ما الآية التالية؟»: آية معروضة، وخيارات، والفهرس الصحيح.
class NextAyahQuestion {
  const NextAyahQuestion({
    required this.promptAyah,
    required this.promptNumber,
    required this.options,
    required this.correctIndex,
  });

  final String promptAyah;
  final int promptNumber;
  final List<String> options;
  final int correctIndex;
}

class NextAyahQuiz {
  const NextAyahQuiz._();

  /// يبني أسئلة من آيات سورة. كل سؤال: آية i، والجواب الآية i+1، والمشتتات
  /// آيات أخرى من السورة نفسها. تحتاج السورة خمس آيات على الأقل.
  static List<NextAyahQuestion> build(
    List<String> ayahs, {
    int count = 10,
    Random? random,
    int optionCount = 4,
  }) {
    if (ayahs.length < optionCount + 1) return const [];
    final rnd = random ?? Random();
    final starts = List<int>.generate(ayahs.length - 1, (i) => i)..shuffle(rnd);
    final questions = <NextAyahQuestion>[];

    for (final i in starts.take(count)) {
      final answer = ayahs[i + 1];
      final pool = <int>[
        for (var j = 0; j < ayahs.length; j++)
          if (j != i && j != i + 1 && ayahs[j] != answer) j,
      ]..shuffle(rnd);
      if (pool.length < optionCount - 1) continue;

      final options = <String>[
        answer,
        for (final j in pool.take(optionCount - 1)) ayahs[j],
      ]..shuffle(rnd);

      questions.add(
        NextAyahQuestion(
          promptAyah: ayahs[i],
          promptNumber: i + 1,
          options: options,
          correctIndex: options.indexOf(answer),
        ),
      );
    }
    return questions;
  }
}
