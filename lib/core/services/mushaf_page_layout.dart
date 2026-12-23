/// آية في صفحة مصحف.
typedef PageAyah = ({int surahId, int ayah, String text});

/// مقطع متصل من سورة واحدة داخل الصفحة.
class PageBlock {
  PageBlock({
    required this.surahId,
    required this.surahName,
    required this.startsSurah,
    this.basmala,
  });

  final int surahId;
  final String surahName;

  /// تبدأ السورة في هذه الصفحة فيُعرض إطار اسمها.
  final bool startsSurah;

  /// بسملة تُعرض في سطر مستقل (لا تكون للفاتحة ولا للتوبة).
  final String? basmala;
  final List<PageAyah> ayahs = [];
}

typedef MushafPage = ({int number, int juz, List<PageBlock> blocks});

/// تجميع آيات الصفحة [page] من بيانات `assets/quran.json`.
MushafPage buildMushafPage(List<dynamic> surahs, int page) {
  final blocks = <PageBlock>[];
  var juz = 1;
  for (final surah in surahs) {
    final surahId = surah['number'] as int;
    PageBlock? block;
    for (final ayah in surah['ayahs'] as List) {
      if (ayah['page'] != page) continue;
      final number = ayah['numberInSurah'] as int;
      var text = (ayah['text'] as String).replaceAll('\uFEFF', '').trim();
      if (block == null) {
        if (blocks.isEmpty) juz = ayah['juz'] as int;
        String? basmala;
        // البيانات تدمج البسملة في أول آية من السورة: أول أربع كلمات
        if (number == 1 && surahId != 1 && surahId != 9) {
          final words = text.split(' ');
          if (words.length > 4) {
            basmala = words.take(4).join(' ');
            text = words.skip(4).join(' ');
          }
        }
        block = PageBlock(
          surahId: surahId,
          surahName: surah['name'] as String,
          startsSurah: number == 1,
          basmala: basmala,
        );
        blocks.add(block);
      }
      block.ayahs.add((surahId: surahId, ayah: number, text: text));
    }
  }
  return (number: page, juz: juz, blocks: blocks);
}

String arabicDigits(int number) => number.toString().replaceAllMapped(
  RegExp(r'\d'),
  (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)),
);
