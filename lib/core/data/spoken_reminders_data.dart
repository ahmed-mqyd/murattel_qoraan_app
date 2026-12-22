/// صيغة واحدة من تذكير ناطق: نص الإشعار واسم ملف صوته (إن وُجد).
class SpokenVariant {
  const SpokenVariant(this.body, {this.sound});

  final String body;

  /// اسم ملف الصوت دون امتداد (res/raw على أندرويد). null = صوت النظام.
  /// أضف الاسم إلى [kAvailableSpokenSounds] بعد وضع الملف فعلياً في التطبيق.
  final String? sound;
}

/// نوع تذكير ناطق: مفتاح يُحفظ في الإعدادات، وأوقات يومية افتراضية.
class SpokenType {
  const SpokenType({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.slots,
    required this.variants,
    this.fridayExtraSlots = const [],
  });

  final String key;
  final String title;
  final String subtitle;

  /// أوقات الإرسال اليومية بالدقائق من منتصف الليل.
  final List<int> slots;
  final List<int> fridayExtraSlots;
  final List<SpokenVariant> variants;
}

/// الملفات الصوتية الموجودة فعلاً في التطبيق. فارغة حتى تصل التسجيلات،
/// فتعمل التذكيرات بصوت النظام دون أي خطأ.
const Set<String> kAvailableSpokenSounds = {};

int _h(int hour, [int minute = 0]) => hour * 60 + minute;

final List<SpokenType> kSpokenTypes = [
  SpokenType(
    key: 'dhikr',
    title: 'اذكر الله',
    subtitle: 'تذكير بالتسبيح على مدار النهار',
    slots: [_h(8), _h(11), _h(14), _h(17), _h(20)],
    variants: const [
      SpokenVariant('اذكر الله… سبحان الله وبحمده', sound: 'dhikr_allah_1'),
      SpokenVariant('اذكر الله… سبحان الله العظيم', sound: 'dhikr_allah_2'),
    ],
  ),
  SpokenType(
    key: 'salah_nabi',
    title: 'الصلاة على النبي ﷺ',
    subtitle: 'وتكثر يوم الجمعة',
    slots: [_h(9, 30), _h(13, 30), _h(17, 30)],
    fridayExtraSlots: [_h(10), _h(12), _h(15), _h(19)],
    variants: const [
      SpokenVariant('اللهم صلِّ وسلِّم على نبيّنا محمد', sound: 'salah_nabi_1'),
      SpokenVariant('صلّوا على النبي ﷺ', sound: 'salah_nabi_2'),
    ],
  ),
  SpokenType(
    key: 'istighfar',
    title: 'الاستغفار',
    subtitle: 'صباحاً وعصراً وقبل النوم',
    slots: [_h(7, 30), _h(16, 30), _h(21, 30)],
    variants: const [
      SpokenVariant('أَسْتَغْفِرُ اللهَ', sound: 'istighfar_1'),
      SpokenVariant(
        'أَسْتَغْفِرُ اللهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ، الْحَيَّ الْقَيُّومَ، وَأَتُوبُ إِلَيْهِ',
        sound: 'istighfar_2',
      ),
    ],
  ),
  SpokenType(
    key: 'tasbih',
    title: 'التهليل والحوقلة والتكبير',
    subtitle: 'لا إله إلا الله، لا حول ولا قوة إلا بالله، الله أكبر',
    slots: [_h(10), _h(19)],
    variants: const [
      SpokenVariant(
        'لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
        sound: 'tahlil_1',
      ),
      SpokenVariant(
        'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللهِ',
        sound: 'hawqala_1',
      ),
      SpokenVariant(
        'اللهُ أَكْبَرُ، اللهُ أَكْبَرُ، اللهُ أَكْبَرُ',
        sound: 'takbir_1',
      ),
    ],
  ),
  SpokenType(
    key: 'hifz',
    title: 'تحصين من العين والحسد',
    subtitle: 'أدعية ثابتة للتحصين صباحاً ومساءً',
    slots: [_h(7), _h(18)],
    variants: const [
      SpokenVariant(
        'أَعُوذُ بِكَلِمَاتِ اللهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
        sound: 'hifz_1',
      ),
      SpokenVariant(
        'بِسْمِ اللهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
        sound: 'hifz_2',
      ),
      SpokenVariant(
        'اللَّهُمَّ رَبَّ النَّاسِ، أَذْهِبِ الْبَأْسَ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا',
        sound: 'eye_1',
      ),
    ],
  ),
  SpokenType(
    key: 'rizq',
    title: 'دعاء الرزق',
    subtitle: 'مرة كل صباح',
    slots: [_h(6, 30)],
    variants: const [
      SpokenVariant(
        'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ، وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ',
        sound: 'rizq_1',
      ),
      SpokenVariant(
        'رَبِّ إِنِّي لِمَا أَنزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ',
        sound: 'rizq_2',
      ),
    ],
  ),
];
