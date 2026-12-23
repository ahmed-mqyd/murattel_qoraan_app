import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/assistant_parser.dart';

void main() {
  List<AssistantAction> actions(String s) =>
      AssistantParser.parse(s).map((c) => c.action).toList();

  test('المثال المطلوب: فتح وتحميل بصوت قارئ', () {
    final commands = AssistantParser.parse(
      'أريد فتح سورة الواقعة وتحميلها بصوت فارس عباد',
    );
    expect(commands.map((c) => c.action), [
      AssistantAction.openSurah,
      AssistantAction.downloadSurah,
    ]);
    expect(commands.every((c) => c.surah!.id == 56), isTrue);
    expect(commands.last.reciter!.key, 'faresabbad');
  });

  test('التشغيل والقارئ', () {
    final c = AssistantParser.parse('شغل سورة الكهف بصوت السديس').single;
    expect(c.action, AssistantAction.playSurah);
    expect(c.surah!.id, 18);
    expect(c.reciter!.key, 'sudais');
  });

  test('اسم القارئ لا يُقرأ اسم سورة', () {
    final c = AssistantParser.parse(
      'شغل سورة يس بصوت محمد صديق المنشاوي',
    ).single;
    expect(c.surah!.id, 36);
    expect(c.reciter!.key, 'minshawi');
  });

  test('الآية برقم هندي، وآية الكرسي', () {
    expect(
      AssistantParser.parse('افتح سورة البقرة الآية ٢٥٥').single.ayah,
      255,
    );
    final kursi = AssistantParser.parse('افتح آية الكرسي').single;
    expect([kursi.surah!.id, kursi.ayah], [2, 255]);
  });

  test('آية خارج السورة لا تُنفَّذ', () {
    expect(actions('افتح سورة الفاتحة الآية 40'), isEmpty);
  });

  test('اسم السورة وحده يفتحها، والحرف المفرد يحتاج كلمة سورة', () {
    expect(AssistantParser.parse('الملك').single.surah!.id, 67);
    expect(AssistantParser.parse('سورة ق').single.surah!.id, 50);
    expect(actions('ق'), isEmpty);
  });

  test('كل السور الـ١١٤ تُعرف باسمها', () {
    for (final s in SurahMetas.all) {
      final c = AssistantParser.parse('افتح سورة ${s.arabicName}');
      expect(c.single.surah!.id, s.id, reason: s.arabicName);
    }
  });

  test('التسميع غير التشغيل', () {
    expect(actions('سمع لي سورة الملك'), [AssistantAction.practice]);
    expect(actions('اسمعني سورة الملك'), [AssistantAction.playSurah]);
  });

  test('الشاشات', () {
    const cases = {
      'أذكار الصباح': AssistantAction.azkarMorning,
      'اذكار المساء': AssistantAction.azkarEvening,
      'دعاء السفر': AssistantAction.azkarLibrary,
      'متى الصلاة القادمة؟': AssistantAction.prayerTimes,
      'اتجاه القبلة': AssistantAction.qibla,
      'افتح المسبحة': AssistantAction.tasbeeh,
      'ابدأ مراجعة اليوم': AssistantAction.review,
      'ما المحمل؟': AssistantAction.downloads,
      'آية اليوم': AssistantAction.dailyAyah,
      'دروس التجويد': AssistantAction.tajweed,
      'نسخة احتياطية': AssistantAction.backup,
    };
    for (final e in cases.entries) {
      expect(actions(e.key), [e.value], reason: e.key);
    }
  });

  test('البحث والصفحة والجزء', () {
    final search = AssistantParser.parse('آيات فيها الصبر').single;
    expect(search.action, AssistantAction.searchQuran);
    expect(search.query, 'الصبر');
    expect(AssistantParser.parse('ابحث عن سورة').single.query, 'سوره');
    expect(AssistantParser.parse('افتح صفحة ٥٠').single.number, 50);
    expect(
      AssistantParser.parse('الجزء 30').single.action,
      AssistantAction.openJuz,
    );
    expect(actions('صفحة 700'), isEmpty);
  });

  test('الإعدادات والمتابعة والإيقاف', () {
    expect(actions('تابع من حيث وقفت'), [AssistantAction.continueReading]);
    expect(actions('أوقف التلاوة'), [AssistantAction.stopAudio]);
    expect(actions('فعّل الوضع الداكن'), [AssistantAction.darkMode]);
    expect(actions('كبّر الخط'), [AssistantAction.biggerFont]);
  });

  test('حذف التنزيل أمر وحده', () {
    final c = AssistantParser.parse('احذف سورة الكهف بصوت السديس').single;
    expect(c.action, AssistantAction.deleteDownload);
    expect([c.surah!.id, c.reciter!.key], [18, 'sudais']);
    expect(actions('احذف التحميلات'), [AssistantAction.downloads]);
    expect(actions('احذف'), isEmpty);
  });

  test('خطأ إملائي بحرف واحد يُصحَّح ويُطلب تأكيده', () {
    final c = AssistantParser.parse('افتح سورة الواقعع').single;
    expect([c.surah!.id, c.corrected], [56, true]);
    expect(AssistantParser.parse('سورة البقره').single.corrected, isFalse);
    expect(actions('سورة زززز'), isEmpty);
  });

  test('سؤال التقدّم', () {
    expect(actions('كم حفظت؟'), [AssistantAction.progress]);
  });

  test('ما لا يُفهم لا يُخمَّن', () {
    for (final s in ['', '   ', 'كيف الطقس', 'هل يجوز كذا', '١٢٣']) {
      expect(actions(s), isEmpty, reason: s);
    }
  });
}
