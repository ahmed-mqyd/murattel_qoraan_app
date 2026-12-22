import 'dart:math' as math;

/// حالة كلمة من المقطع المستهدف بعد مقارنتها بما نطقه القارئ.
enum WordStatus {
  /// نُطقت صحيحة.
  correct,

  /// نُطق مكانها شيء آخر (يظهر في [EvaluationWord.heard]).
  wrong,

  /// لم تُنطق (فاتت القارئ).
  missed,
}

class EvaluationWord {
  const EvaluationWord({
    required this.text,
    required this.status,
    this.heard,
    this.ayah,
    this.wordInAyah,
  });

  final String text;
  final WordStatus status;

  /// رقم الآية التي تنتمي إليها الكلمة، وترتيبها داخلها (من ١)، إن عُلما.
  final int? ayah;
  final int? wordInAyah;

  /// ما التقطه التعرف مكان الكلمة، حين تكون [status] = wrong.
  final String? heard;

  bool get isCorrect => status == WordStatus.correct;
}

class RecitationResult {
  const RecitationResult({
    required this.score,
    required this.words,
    required this.extras,
    required this.trailingMissed,
  });

  final double score;
  final List<EvaluationWord> words;

  /// كلمات نطقها القارئ ولا مقابل لها في المقطع.
  final List<String> extras;

  /// عدد الكلمات المفقودة في آخر المقطع على التوالي (توقف مبكر).
  final int trailingMissed;

  int get wrongCount => words.where((w) => w.status == WordStatus.wrong).length;
  int get missedCount =>
      words.where((w) => w.status == WordStatus.missed).length;
}

/// مقارنة حتمية بين نص المقطع المستهدف وما التقطه التعرف على الكلام: محاذاة
/// بأسلوب المسافة التحريرية على مستوى الكلمات، ثم تصنيف كل كلمة.
class RecitationEvaluator {
  const RecitationEvaluator._();

  static const double threshold = 0.75;
  static const double _delCost = 1.0; // كلمة مستهدفة فاتت القارئ
  static const double _insCost = 0.8; // كلمة زائدة نطقها القارئ

  /// تطبيع الكلمة للمقارنة: إزالة التشكيل وعلامات الضبط وتوحيد صور الحروف
  /// التي يكتبها محرك التعرف بشكل مختلف عن الرسم القرآني.
  static String normalize(String input) {
    var s = input;
    s = s.replaceAll(
      RegExp(
        r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0640]',
      ),
      '',
    );
    s = s.replaceAll(RegExp('[أإآٱ]'), 'ا');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    s = s.replaceAll('ء', '');
    s = s.replaceAll(RegExp(r'[^\u0621-\u064A]'), '');
    return s;
  }

  static double similarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    if ((a.length - b.length).abs() > 3) return 0.0;
    final dist = _levenshtein(a, b);
    final maxLen = math.max(a.length, b.length);
    return 1.0 - dist / maxLen;
  }

  static int _levenshtein(String a, String b) {
    final m = a.length, n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (int i = 1; i <= m; i++) {
      curr[0] = i;
      for (int j = 1; j <= n; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }

  static List<String> _stripPrefixIfMatch(
    List<String> words,
    List<String> prefix,
  ) {
    if (words.length < prefix.length) return words;
    for (int i = 0; i < prefix.length; i++) {
      if (similarity(words[i], prefix[i]) < threshold) return words;
    }
    return words.sublist(prefix.length);
  }

  static double _subCost(double s) => s >= threshold ? (1.0 - s) * 0.5 : 1.5;

  static RecitationResult evaluate(
    List<String> displayWords,
    String recitedText, {
    List<int>? ayahOfWord,
    List<int>? wordInAyah,
  }) {
    final targetNorm = displayWords.map(normalize).toList();
    final spokenRaw = recitedText
        .split(RegExp(r'\s+'))
        .where((w) => normalize(w).isNotEmpty)
        .toList();
    var spoken = spokenRaw;
    var spokenNorm = spokenRaw.map(normalize).toList();

    // الاستعاذة لا تُحسب على القارئ، والبسملة كذلك إن لم تكن ضمن المقطع نفسه
    void strip(List<String> prefix) {
      final cut = _stripPrefixIfMatch(spokenNorm, prefix);
      if (cut.length != spokenNorm.length) {
        final removed = spokenNorm.length - cut.length;
        spoken = spoken.sublist(removed);
        spokenNorm = cut;
      }
    }

    strip(const ['اعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم']);
    const basmala = ['بسم', 'الله', 'الرحمن', 'الرحيم'];
    final targetStartsWithBasmala =
        targetNorm.length >= 4 &&
        targetNorm.sublist(0, 4).join(' ') == basmala.join(' ');
    if (!targetStartsWithBasmala) strip(basmala);

    final n = targetNorm.length;
    final m = spokenNorm.length;

    final sim = List.generate(
      n,
      (i) => List<double>.generate(
        m,
        (j) => similarity(targetNorm[i], spokenNorm[j]),
      ),
    );

    final dp = List.generate(n + 1, (_) => List<double>.filled(m + 1, 0));
    for (int i = 1; i <= n; i++) {
      dp[i][0] = i * _delCost;
    }
    for (int j = 1; j <= m; j++) {
      dp[0][j] = j * _insCost;
    }
    for (int i = 1; i <= n; i++) {
      for (int j = 1; j <= m; j++) {
        // المطابقة الجيدة شبه مجانية، والمحاولة الخاطئة أرخص من (حذف + زيادة)
        // حتى تنحاز المحاذاة لاعتبارها كلمة منطوقة خاطئة لا كلمتين منفصلتين
        dp[i][j] = math.min(
          dp[i - 1][j - 1] + _subCost(sim[i - 1][j - 1]),
          math.min(dp[i - 1][j] + _delCost, dp[i][j - 1] + _insCost),
        );
      }
    }

    // التتبع العكسي: كل كلمة مستهدفة إما مطابقة أو مبدَّلة أو فائتة،
    // وكل كلمة منطوقة بلا مقابل تُعدّ زائدة
    final status = List<WordStatus>.filled(n, WordStatus.missed);
    final heard = List<String?>.filled(n, null);
    final extras = <String>[];
    int i = n, j = m;
    while (i > 0 && j > 0) {
      final s = sim[i - 1][j - 1];
      // عند تساوي التكلفة نفضّل اعتبار الكلمة المستهدفة فائتة قبل مطابقتها،
      // فتُنسب الكلمة المكررة (مثل «الله») إلى أول موضع لها لا آخره، ويظهر
      // التوقف المبكر في آخر المقطع لا في وسطه
      if ((dp[i][j] - (dp[i - 1][j] + _delCost)).abs() < 1e-9) {
        i--; // فائتة
      } else if ((dp[i][j] - (dp[i - 1][j - 1] + _subCost(s))).abs() < 1e-9) {
        if (s >= threshold) {
          status[i - 1] = WordStatus.correct;
        } else {
          status[i - 1] = WordStatus.wrong;
          heard[i - 1] = spoken[j - 1];
        }
        i--;
        j--;
      } else {
        extras.add(spoken[j - 1]);
        j--;
      }
    }
    while (j > 0) {
      extras.add(spoken[j - 1]);
      j--;
    }

    final correct = status.where((x) => x == WordStatus.correct).length;
    final score = n == 0
        ? 0.0
        : (100.0 * correct / n).clamp(0.0, 100.0).roundToDouble();

    int trailingMissed = 0;
    for (int k = n - 1; k >= 0 && status[k] != WordStatus.correct; k--) {
      trailingMissed++;
    }

    return RecitationResult(
      score: score,
      words: [
        for (int k = 0; k < n; k++)
          EvaluationWord(
            text: displayWords[k],
            status: status[k],
            heard: heard[k],
            ayah: ayahOfWord != null && k < ayahOfWord.length
                ? ayahOfWord[k]
                : null,
            wordInAyah: wordInAyah != null && k < wordInAyah.length
                ? wordInAyah[k]
                : null,
          ),
      ],
      extras: extras.reversed.toList(),
      trailingMissed: trailingMissed,
    );
  }
}
