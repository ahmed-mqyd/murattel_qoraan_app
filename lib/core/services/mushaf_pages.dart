import 'package:murattel_qoraan_app/core/data/azkar_library_data.dart';

/// عدد صفحات مصحف المدينة.
const int kMushafPageCount = 604;

/// آيات الصفحات من [from] إلى [to] (شاملة) بترتيبها في المصحف، من بيانات
/// `assets/quran.json` (لكل آية حقل `page`). يُصحَّح المدى إلى 1..604.
List<AyahRef> ayahsInPageRange(List<dynamic> surahs, int from, int to) {
  var a = from.clamp(1, kMushafPageCount);
  var b = to.clamp(1, kMushafPageCount);
  if (a > b) {
    final t = a;
    a = b;
    b = t;
  }
  final out = <AyahRef>[];
  for (final s in surahs) {
    final surahId = s['number'] as int;
    for (final ayah in s['ayahs'] as List) {
      final page = ayah['page'] as int;
      if (page >= a && page <= b) {
        out.add(AyahRef(surahId, ayah['numberInSurah'] as int));
      }
    }
  }
  return out;
}
