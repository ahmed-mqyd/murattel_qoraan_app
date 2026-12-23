/// يحدّد صفحة مصحف المدينة من نص مقروء آلياً من صورتها. النص المقروء مشوَّه
/// عادةً، فلا يُعرض أبداً؛ يُستعمل فقط لمعرفة رقم الصفحة بمقارنة مقاطع
/// الحروف مع `assets/quran.json`.
library;

typedef PageMatch = ({int page, double score});

/// يحذف التشكيل والألفات (رسمها يختلف بين العثماني والقراءة الآلية).
String normalizeForMatch(String text) => text
    .replaceAll('و\u0670', 'ا')
    .replaceAll(
      RegExp('[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640]'),
      '',
    )
    .replaceAll(RegExp('[أإآٱا]'), '')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp('[^\u0621-\u064a]'), '');

Set<String> _grams(String s) => {
  for (var i = 0; i + 4 <= s.length; i++) s.substring(i, i + 4),
};

class PageMatcher {
  /// [surahs] قائمة السور كما في `assets/quran.json`.
  PageMatcher(List<dynamic> surahs) {
    final text = <int, StringBuffer>{};
    for (final surah in surahs) {
      for (final ayah in surah['ayahs'] as List) {
        (text[ayah['page'] as int] ??= StringBuffer()).write(
          normalizeForMatch(ayah['text'] as String),
        );
      }
    }
    for (final e in text.entries) {
      final grams = _grams(e.value.toString());
      _pages[e.key] = grams;
      for (final g in grams) {
        _frequency[g] = (_frequency[g] ?? 0) + 1;
      }
    }
  }

  final Map<int, Set<String>> _pages = {};
  final Map<String, int> _frequency = {};

  /// الصفحة المطابقة، أو null إن كان النص قليلاً أو لا تتقدّم صفحة بوضوح.
  PageMatch? match(String recognized) {
    final query = _grams(normalizeForMatch(recognized));
    var best = (page: 0, score: 0.0);
    var second = 0.0;
    for (final e in _pages.entries) {
      var score = 0.0;
      for (final g in query) {
        if (e.value.contains(g)) score += 1 / _frequency[g]!;
      }
      if (score > best.score) {
        second = best.score;
        best = (page: e.key, score: score);
      } else if (score > second) {
        second = score;
      }
    }
    if (best.score < 3 || best.score < second * 1.4) return null;
    return best;
  }
}
