/// مثال قرآني على حكم تجويدي.
class TajweedExample {
  const TajweedExample(this.text, this.ref, {this.note});
  final String text;
  final String ref;
  final String? note;
}

/// حكم واحد داخل درس.
class TajweedRule {
  const TajweedRule({
    required this.name,
    required this.definition,
    this.letters,
    this.examples = const [],
  });
  final String name;
  final String definition;
  final String? letters;
  final List<TajweedExample> examples;
}

class TajweedLesson {
  const TajweedLesson({
    required this.title,
    required this.summary,
    required this.rules,
  });
  final String title;
  final String summary;
  final List<TajweedRule> rules;
}

/// دروس التجويد (برواية حفص عن عاصم). مراجعة مقرئ مطلوبة قبل النشر.
const List<TajweedLesson> kTajweedLessons = [
  TajweedLesson(
    title: 'أحكام النون الساكنة والتنوين',
    summary: 'أربعة أحكام بحسب الحرف الذي يأتي بعدهما.',
    rules: [
      TajweedRule(
        name: 'الإظهار',
        definition:
            'النطق بالنون الساكنة أو التنوين واضحاً من غير غنة زائدة، إذا جاء بعدهما حرف من حروف الحلق.',
        letters: 'ء هـ ع ح غ خ',
        examples: [TajweedExample('مَنْ آمَنَ', 'البقرة ٦٢')],
      ),
      TajweedRule(
        name: 'الإدغام بغنة',
        definition:
            'إدخال النون الساكنة أو التنوين في الحرف الذي بعدهما مع غنة، إذا جاء بعدهما حرف من حروف «ينمو».',
        letters: 'ي ن م و',
        examples: [TajweedExample('مَن يَقُولُ', 'البقرة ٨')],
      ),
      TajweedRule(
        name: 'الإدغام بغير غنة',
        definition:
            'إدخال النون أو التنوين في اللام أو الراء إدخالاً كاملاً بلا غنة.',
        letters: 'ل ر',
        examples: [TajweedExample('مِّن رَّبِّهِمْ', 'البقرة ٥')],
      ),
      TajweedRule(
        name: 'الإقلاب',
        definition:
            'قلب النون الساكنة أو التنوين ميماً مخفاة مع غنة، إذا جاء بعدهما حرف الباء.',
        letters: 'ب',
        examples: [TajweedExample('مِن بَعْدِ مِيثَاقِهِ', 'البقرة ٢٧')],
      ),
      TajweedRule(
        name: 'الإخفاء',
        definition:
            'النطق بالنون أو التنوين بصفة بين الإظهار والإدغام مع غنة، إذا جاء بعدهما أحد خمسة عشر حرفاً.',
        letters: 'ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك',
        examples: [TajweedExample('مِن تَحْتِهَا', 'البقرة ٢٥')],
      ),
    ],
  ),
  TajweedLesson(
    title: 'أحكام الميم الساكنة',
    summary: 'ثلاثة أحكام بحسب الحرف الذي يأتي بعد الميم الساكنة.',
    rules: [
      TajweedRule(
        name: 'الإخفاء الشفوي',
        definition: 'إخفاء الميم الساكنة مع غنة إذا جاء بعدها حرف الباء.',
        letters: 'ب',
        examples: [TajweedExample('تَرْمِيهِم بِحِجَارَةٍ', 'الفيل ٤')],
      ),
      TajweedRule(
        name: 'الإدغام الشفوي (المتماثلين)',
        definition: 'إدغام الميم الساكنة في ميم بعدها مع غنة.',
        letters: 'م',
        examples: [TajweedExample('لَهُم مَّا يَشَاءُونَ', 'الزمر ٣٤')],
      ),
      TajweedRule(
        name: 'الإظهار الشفوي',
        definition:
            'إظهار الميم الساكنة إذا جاء بعدها أي حرف غير الباء والميم، ويُعتنى بإظهارها عند الواو والفاء.',
        letters: 'باقي الحروف',
        examples: [TajweedExample('هُمْ فِيهَا', 'البقرة ٢٥')],
      ),
    ],
  ),
  TajweedLesson(
    title: 'المدود',
    summary: 'إطالة الصوت بحرف المد، وتختلف مقاديرها بحسب السبب.',
    rules: [
      TajweedRule(
        name: 'المد الطبيعي',
        definition:
            'مد لا يقوم ذات الحرف إلا به، ولا سبب له من همز أو سكون. مقداره حركتان.',
        examples: [TajweedExample('قَالَ', 'يوسف ٦٤', note: 'مقدار حركتين')],
      ),
      TajweedRule(
        name: 'المد المتصل',
        definition:
            'أن يأتي بعد حرف المد همز في الكلمة نفسها. واجب، ومقداره في رواية حفص أربع أو خمس حركات.',
        examples: [TajweedExample('السَّمَاءِ', 'البقرة ٢٢')],
      ),
      TajweedRule(
        name: 'المد المنفصل',
        definition:
            'أن يأتي بعد حرف المد همز في كلمة أخرى. جائز، ومقداره في رواية حفص أربع أو خمس حركات.',
        examples: [TajweedExample('إِنَّا أَعْطَيْنَاكَ', 'الكوثر ١')],
      ),
      TajweedRule(
        name: 'المد العارض للسكون',
        definition:
            'أن يأتي بعد حرف المد حرف متحرك يسكن للوقف. يجوز فيه حركتان أو أربع أو ست عند الوقف.',
        examples: [
          TajweedExample('الْعَالَمِينَ', 'الفاتحة ٢', note: 'عند الوقف'),
        ],
      ),
      TajweedRule(
        name: 'المد اللازم',
        definition:
            'أن يأتي بعد حرف المد سكون أصلي ثابت وصلاً ووقفاً. واجب، ومقداره ست حركات.',
        examples: [TajweedExample('الضَّالِّينَ', 'الفاتحة ٧')],
      ),
    ],
  ),
  TajweedLesson(
    title: 'الغنة والقلقلة',
    summary: 'صفتان من صفات الحروف تظهران في النطق.',
    rules: [
      TajweedRule(
        name: 'الغنة',
        definition:
            'صوت لطيف يخرج من الخيشوم، وتكون أظهر ما تكون في النون والميم المشددتين، ومقدارها حركتان.',
        letters: 'نّ مّ',
        examples: [TajweedExample('إِنَّ اللَّهَ', 'البقرة ٢٠')],
      ),
      TajweedRule(
        name: 'القلقلة',
        definition:
            'اضطراب في المخرج عند النطق بالحرف الساكن حتى يُسمع له نبرة قوية، وتكون أقوى عند الوقف.',
        letters: 'ق ط ب ج د',
        examples: [
          TajweedExample('أَحَدٌ', 'الإخلاص ١', note: 'عند الوقف'),
          TajweedExample('الْفَلَقِ', 'الفلق ١', note: 'عند الوقف'),
        ],
      ),
    ],
  ),
  TajweedLesson(
    title: 'التفخيم والترقيق',
    summary: 'تغليظ الصوت أو ترقيقه بحسب الحرف وحركته.',
    rules: [
      TajweedRule(
        name: 'حروف الاستعلاء',
        definition:
            'حروف تُنطق مفخمة دائماً، لارتفاع مؤخر اللسان عند النطق بها.',
        letters: 'خ ص ض غ ط ق ظ',
        examples: [TajweedExample('قَالَ', 'يوسف ٦٤')],
      ),
      TajweedRule(
        name: 'لام لفظ الجلالة',
        definition: 'تُفخَّم إذا سبقتها فتحة أو ضمة، وتُرقَّق إذا سبقتها كسرة.',
        examples: [
          TajweedExample('قَالَ اللَّهُ', 'آل عمران ٥٥', note: 'تفخيم'),
          TajweedExample('بِسْمِ اللَّهِ', 'الفاتحة ١', note: 'ترقيق'),
        ],
      ),
    ],
  ),
];
