import '../models/reciter.dart';
import '../models/surah_meta.dart';

/// ما يطلبه المستخدم من المساعد.
enum AssistantAction {
  openSurah,
  playSurah,
  downloadSurah,
  review,
  practice,
  azkarMorning,
  azkarEvening,
  azkarLibrary,
  prayerTimes,
  qibla,
  tasbeeh,
  downloads,
  dailyAyah,
  tajweed,
  mutashabihat,
  backup,
  dhikrCompanion,
  searchQuran,
  openPage,
  openJuz,
  continueReading,
  stopAudio,
  darkMode,
  lightMode,
  biggerFont,
  smallerFont,
  deleteDownload,
  progress,
}

class AssistantCommand {
  const AssistantCommand(
    this.action, {
    this.surah,
    this.ayah,
    this.reciter,
    this.number,
    this.query,
    this.corrected = false,
  });

  final AssistantAction action;
  final SurahMeta? surah;

  /// رقم الآية داخل السورة (يبدأ من ١).
  final int? ayah;
  final Reciter? reciter;

  /// رقم الصفحة أو الجزء.
  final int? number;

  /// نص البحث.
  final String? query;

  /// اسم السورة صُحّح من خطأ إملائي، فيلزم تأكيد المستخدم.
  final bool corrected;
}

/// محلّل أوامر محلي بقواعد ثابتة (بلا ذكاء اصطناعي ولا إنترنت).
///
/// يعيد قائمة فارغة حين لا يفهم الطلب، فلا يخمّن.
class AssistantParser {
  AssistantParser._();

  static final _diacritics = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final _nonWord = RegExp('[^\u0621-\u064A0-9a-z]+');

  static String normalize(String input) {
    var s = input.replaceAll(_diacritics, '');
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i').replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i');
    }
    return s
        .toLowerCase()
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(_nonWord, ' ')
        .trim();
  }

  /// أسماء شائعة غير الاسم الأخير للقارئ.
  static const _reciterAliases = <String, List<String>>{
    'alafasy': ['مشاري', 'العفاسي', 'عفاسي'],
    'abdulbasit': ['عبد الباسط', 'عبدالباسط'],
    'almuaiqly': ['ماهر', 'المعيقلي'],
    'ghamdi': ['الغامدي'],
    'faresabbad': ['فارس عباد', 'فارس'],
    'yasser': ['الدوسري'],
    'islamsobhi': ['اسلام صبحي'],
    'ahmedshafei': ['الشافعي'],
    'husary': ['الحصري'],
    'minshawi': ['المنشاوي'],
    'sudais': ['السديس'],
    'shaatree': ['الشاطري'],
    'ajamy': ['العجمي'],
    'hudhaify': ['الحذيفي'],
  };

  static List<AssistantCommand> parse(String input) {
    var text = ' ${normalize(input)} ';
    if (text.trim().isEmpty) return const [];

    // البحث أولاً: ما بعده كلمات مطلوبة لا أوامر
    final search = RegExp(
      r'^ (?:ابحث (?:لي )?(?:عن|في القران عن)|ايات فيها|اين وردت?|ايه فيها) (.+) $',
    ).firstMatch(text);
    if (search != null) {
      return [
        AssistantCommand(AssistantAction.searchQuran, query: search.group(1)),
      ];
    }

    final place = RegExp(r' (?:ال)?(صفحه|جزء) (\d+) ').firstMatch(text);
    if (place != null) {
      final isPage = place.group(1) == 'صفحه';
      final number = int.parse(place.group(2)!);
      if (number < 1 || number > (isPage ? 604 : 30)) return const [];
      return [
        AssistantCommand(
          isPage ? AssistantAction.openPage : AssistantAction.openJuz,
          number: number,
        ),
      ];
    }

    // القارئ أولاً ثم حذفه، حتى لا يُقرأ «محمد صديق» أنه سورة محمد
    Reciter? reciter;
    for (final r in Reciters.all) {
      final names = [
        r.arabicName,
        ...?_reciterAliases[r.key],
      ].map(normalize).toList()..sort((a, b) => b.length.compareTo(a.length));
      for (final name in names) {
        if (!text.contains(' $name ')) continue;
        reciter = r;
        text = text.replaceFirst(' $name ', ' ');
        break;
      }
      if (reciter != null) break;
    }

    var surah = _findSurah(text);
    var corrected = false;
    if (surah == null) {
      surah = _closestSurah(text);
      corrected = surah != null;
    }
    int? ayah;
    if (text.contains(' ايه الكرسي ')) {
      surah = SurahMetas.all[1];
      ayah = 255;
    } else {
      final match = RegExp(r' (?:ال)?ايه (?:رقم )?(\d+) ').firstMatch(text);
      if (match != null) ayah = int.parse(match.group(1)!);
    }
    if (surah != null &&
        ayah != null &&
        (ayah < 1 || ayah > surah.verseCount)) {
      return const [];
    }

    final words = text.trim().split(' ');
    bool has(List<String> stems) => words.any((w) {
      final bare = w.startsWith('و') || w.startsWith('ف') ? w.substring(1) : w;
      return stems.any((s) => w.startsWith(s) || bare.startsWith(s));
    });
    bool phrase(String p) => text.contains(' ${normalize(p)} ');

    final delete = has(['احذف', 'حذف', 'امسح']);
    final download = has(['حمل', 'تحميل', 'نزل', 'تنزيل']);
    final recite = phrase('سمع لي') || has(['اختبرني', 'تسميع', 'اسمعلك']);
    final play = !recite && has(['شغل', 'تشغيل', 'استمع', 'اسمع', 'سمعني']);
    final open = has(['افتح', 'فتح', 'اقرا', 'قراءه', 'اعرض']);

    if (surah != null) {
      // الحذف أمر وحده: لا يُفتح ولا يُحمَّل معه شيء
      if (delete) {
        return [
          AssistantCommand(
            AssistantAction.deleteDownload,
            surah: surah,
            reciter: reciter,
            corrected: corrected,
          ),
        ];
      }
      if (recite) {
        return [
          AssistantCommand(
            AssistantAction.practice,
            surah: surah,
            corrected: corrected,
          ),
        ];
      }
      return [
        // الفتح ضمني حين يُذكر اسم السورة وحده
        if (open || (!play && !download))
          AssistantCommand(
            AssistantAction.openSurah,
            surah: surah,
            ayah: ayah,
            corrected: corrected,
          ),
        if (download)
          AssistantCommand(
            AssistantAction.downloadSurah,
            surah: surah,
            reciter: reciter,
            corrected: corrected,
          ),
        if (play)
          AssistantCommand(
            AssistantAction.playSurah,
            surah: surah,
            ayah: ayah,
            reciter: reciter,
            corrected: corrected,
          ),
      ];
    }

    if (phrase('كم حفظت') || phrase('ما سلسلتي') || phrase('تقدمي')) {
      return const [AssistantCommand(AssistantAction.progress)];
    }

    AssistantAction? action;
    // الحذف بلا اسم سورة: نفتح التنزيلات ليختار المستخدم بنفسه
    if (delete) {
      return download || has(['التنزيلات', 'التحميلات', 'تنزيلات', 'تحميلات'])
          ? const [AssistantCommand(AssistantAction.downloads)]
          : const [];
    }
    if (phrase('من حيث وقفت') || phrase('اخر موضع') || has(['تابع'])) {
      action = AssistantAction.continueReading;
    } else if (has(['اوقف', 'ايقاف'])) {
      action = AssistantAction.stopAudio;
    } else if (phrase('الوضع الداكن') || phrase('الوضع الليلي')) {
      action = AssistantAction.darkMode;
    } else if (phrase('الوضع الفاتح') || phrase('الوضع النهاري')) {
      action = AssistantAction.lightMode;
    } else if (phrase('كبر الخط')) {
      action = AssistantAction.biggerFont;
    } else if (phrase('صغر الخط')) {
      action = AssistantAction.smallerFont;
    } else if (has([
      'التنزيلات',
      'تنزيلات',
      'التحميلات',
      'تحميلات',
      'المحمل',
    ])) {
      action = AssistantAction.downloads;
    } else if (has(['متشابه', 'المتشابه'])) {
      action = AssistantAction.mutashabihat;
    } else if (has(['مراجعه', 'المراجعه', 'راجع'])) {
      action = AssistantAction.review;
    } else if (recite || has(['احفظ', 'حفظ', 'الحفظ'])) {
      action = AssistantAction.practice;
    } else if (has(['اذكار', 'الاذكار'])) {
      action = has(['الصباح', 'صباح'])
          ? AssistantAction.azkarMorning
          : has(['المساء', 'مساء'])
          ? AssistantAction.azkarEvening
          : AssistantAction.azkarLibrary;
    } else if (has(['دعاء', 'ادعيه', 'الادعيه', 'حصن'])) {
      action = AssistantAction.azkarLibrary;
    } else if (has(['قبله', 'القبله'])) {
      action = AssistantAction.qibla;
    } else if (has([
      'صلاه',
      'الصلاه',
      'مواقيت',
      'المواقيت',
      'اذان',
      'الاذان',
    ])) {
      action = AssistantAction.prayerTimes;
    } else if (has(['مسبحه', 'المسبحه', 'تسبيح'])) {
      action = AssistantAction.tasbeeh;
    } else if (phrase('اية اليوم') || phrase('الاية اليوم')) {
      action = AssistantAction.dailyAyah;
    } else if (has(['تجويد', 'التجويد'])) {
      action = AssistantAction.tajweed;
    } else if (has(['نسخه', 'النسخ', 'استعاده'])) {
      action = AssistantAction.backup;
    } else if (has(['رفيق'])) {
      action = AssistantAction.dhikrCompanion;
    }
    return action == null ? const [] : [AssistantCommand(action)];
  }

  /// سورة وحيدة يختلف اسمها بحرف واحد عمّا بعد كلمة «سورة».
  static SurahMeta? _closestSurah(String text) {
    final typed = RegExp(r' سوره ([^ ]+)').firstMatch(text)?.group(1);
    if (typed == null || typed.length < 4) return null;
    final close = SurahMetas.all
        .where((s) => _oneTypo(typed, normalize(s.arabicName)))
        .toList();
    return close.length == 1 ? close.single : null;
  }

  /// حرف ناقص أو زائد أو مبدَّل، أو حرفان متجاوران معكوسان.
  static bool _oneTypo(String a, String b) {
    if (a == b || (a.length - b.length).abs() > 1) return false;
    var i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    if (a.length > b.length) return a.substring(i + 1) == b.substring(i);
    if (b.length > a.length) return b.substring(i + 1) == a.substring(i);
    if (a.substring(i + 1) == b.substring(i + 1)) return true;
    return i + 1 < a.length &&
        a[i] == b[i + 1] &&
        a[i + 1] == b[i] &&
        a.substring(i + 2) == b.substring(i + 2);
  }

  static SurahMeta? _findSurah(String text) {
    SurahMeta? best;
    var bestLength = 0;
    for (final surah in SurahMetas.all) {
      final name = normalize(surah.arabicName);
      final bare = name.startsWith('ال') ? name.substring(2) : name;
      // الحروف المفردة (ق، ص) لا تُقبل إلا بعد كلمة «سورة»
      final found =
          text.contains(' سوره $name ') ||
          text.contains(' سوره $bare ') ||
          (name.length > 1 && text.contains(' $name '));
      if (found && name.length > bestLength) {
        best = surah;
        bestLength = name.length;
      }
    }
    return best;
  }
}
