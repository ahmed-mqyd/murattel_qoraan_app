/// مرجع آية (سورة، رقم الآية). النص يُجلب من مصدر القرآن لا يُكتب هنا،
/// فلا تتسرب أخطاء النسخ إلى النص القرآني.
class DailyAyahRef {
  const DailyAyahRef(this.surahId, this.ayah);
  final int surahId;
  final int ayah;
}

/// آيات مختارة للتدبر اليومي (تثبيت، ورجاء، وصبر، وذكر، وأخلاق).
const List<DailyAyahRef> kDailyAyahs = [
  DailyAyahRef(2, 152), // فاذكروني أذكركم
  DailyAyahRef(2, 153), // استعينوا بالصبر والصلاة
  DailyAyahRef(2, 186), // فإني قريب
  DailyAyahRef(2, 286), // لا يكلف الله نفساً إلا وسعها
  DailyAyahRef(3, 139), // ولا تهنوا ولا تحزنوا
  DailyAyahRef(3, 173), // حسبنا الله ونعم الوكيل
  DailyAyahRef(4, 28), // وخلق الإنسان ضعيفاً
  DailyAyahRef(5, 2), // وتعاونوا على البر والتقوى
  DailyAyahRef(6, 162), // إن صلاتي ونسكي
  DailyAyahRef(7, 56), // إن رحمة الله قريب من المحسنين
  DailyAyahRef(8, 46), // واصبروا إن الله مع الصابرين
  DailyAyahRef(9, 40), // لا تحزن إن الله معنا
  DailyAyahRef(10, 62), // ألا إن أولياء الله
  DailyAyahRef(11, 112), // فاستقم كما أمرت
  DailyAyahRef(12, 86), // إنما أشكو بثي وحزني إلى الله
  DailyAyahRef(12, 87), // ولا تيأسوا من روح الله
  DailyAyahRef(13, 28), // ألا بذكر الله تطمئن القلوب
  DailyAyahRef(14, 7), // لئن شكرتم لأزيدنكم
  DailyAyahRef(15, 9), // إنا نحن نزلنا الذكر
  DailyAyahRef(16, 128), // إن الله مع الذين اتقوا
  DailyAyahRef(17, 9), // إن هذا القرآن يهدي للتي هي أقوم
  DailyAyahRef(18, 28), // واصبر نفسك مع الذين يدعون ربهم
  DailyAyahRef(20, 46), // إنني معكما أسمع وأرى
  DailyAyahRef(21, 87), // لا إله إلا أنت سبحانك
  DailyAyahRef(29, 69), // والذين جاهدوا فينا
  DailyAyahRef(30, 21), // ومن آياته أن خلق لكم من أنفسكم أزواجاً
  DailyAyahRef(39, 53), // لا تقنطوا من رحمة الله
  DailyAyahRef(40, 60), // ادعوني أستجب لكم
  DailyAyahRef(41, 30), // إن الذين قالوا ربنا الله ثم استقاموا
  DailyAyahRef(49, 10), // إنما المؤمنون إخوة
  DailyAyahRef(49, 13), // إن أكرمكم عند الله أتقاكم
  DailyAyahRef(57, 4), // وهو معكم أين ما كنتم
  DailyAyahRef(65, 2), // ومن يتق الله يجعل له مخرجاً
  DailyAyahRef(65, 3), // ومن يتوكل على الله فهو حسبه
  DailyAyahRef(93, 3), // ما ودعك ربك وما قلى
  DailyAyahRef(94, 6), // إن مع العسر يسراً
];
