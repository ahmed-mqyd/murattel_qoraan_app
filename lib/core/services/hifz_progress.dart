import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';

/// تقدم الحفظ في سورة: عدد الآيات المضافة للمراجعة (اتحاد النطاقات).
class SurahProgress {
  const SurahProgress(this.surahId, this.memorized, this.total);
  final int surahId;
  final int memorized;
  final int total;

  double get ratio => total == 0 ? 0 : memorized / total;
  bool get isComplete => memorized >= total;
}

class HifzProgress {
  const HifzProgress._();

  /// تقدم كل سورة لها مقاطع، مرتبة بحسب رقم السورة. النطاقات المتداخلة
  /// تُحسب مرة واحدة.
  static List<SurahProgress> bySurah(List<HifzReviewItem> items) {
    final covered = <int, Set<int>>{};
    for (final item in items) {
      final set = covered.putIfAbsent(item.surahId, () => <int>{});
      final total = SurahMetas.byId(item.surahId).verseCount;
      final end = item.endAyah > total ? total : item.endAyah;
      for (var a = item.startAyah; a <= end; a++) {
        set.add(a);
      }
    }
    final ids = covered.keys.toList()..sort();
    return [
      for (final id in ids)
        SurahProgress(id, covered[id]!.length, SurahMetas.byId(id).verseCount),
    ];
  }

  static int totalAyahs(List<HifzReviewItem> items) =>
      bySurah(items).fold(0, (sum, s) => sum + s.memorized);
}
