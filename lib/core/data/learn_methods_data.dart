import 'package:murattel_qoraan_app/core/routes/app_routes.dart';

/// طريقة للحفظ أو للفهم، مع شاشة في التطبيق تطبّقها (إن وُجدت).
class LearnMethod {
  const LearnMethod({
    required this.title,
    required this.body,
    this.actionLabel,
    this.actionRoute,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final String? actionRoute;
}

/// فضل تعلّم القرآن (للتشجيع) مع مصدره.
class LearnEncouragement {
  const LearnEncouragement(this.text, this.source);
  final String text;
  final String source;
}

const List<LearnEncouragement> kEncouragements = [
  LearnEncouragement(
    '﴿وَلَقَدْ يَسَّرْنَا الْقُرْآنَ لِلذِّكْرِ فَهَلْ مِن مُّدَّكِرٍ﴾',
    'القمر ١٧',
  ),
  LearnEncouragement(
    'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
    'رواه البخاري (٥٠٢٧)',
  ),
  LearnEncouragement(
    'الَّذِي يَقْرَأُ الْقُرْآنَ وَهُوَ مَاهِرٌ بِهِ مَعَ السَّفَرَةِ الْكِرَامِ الْبَرَرَةِ، وَالَّذِي يَقْرَأُ الْقُرْآنَ وَيَتَتَعْتَعُ فِيهِ وَهُوَ عَلَيْهِ شَاقٌّ لَهُ أَجْرَانِ',
    'متفق عليه (البخاري ٤٩٣٧، مسلم ٧٩٨) — بشارة لمن يتعثر ويستمر',
  ),
];

const List<LearnMethod> kMemorizationMethods = [
  LearnMethod(
    title: 'افهم قبل أن تحفظ',
    body:
        'اقرأ تفسير الآيات (التفسير الميسّر في شاشة المصحف) قبل حفظها. المعنى يربط الكلمات ببعضها فيسهل استحضارها.',
    actionLabel: 'افتح المصحف',
    actionRoute: Routes.home,
  ),
  LearnMethod(
    title: 'قسّم المقطع إلى أجزاء صغيرة',
    body:
        'احفظ ثلاث إلى خمس آيات في الجلسة، ولا تنتقل لما بعدها حتى تتقن ما قبلها. الجزء الصغير أسهل للذاكرة وأقل إحباطاً.',
  ),
  LearnMethod(
    title: 'استمع ثم ردّد خلف القارئ',
    body:
        'استمع للآية مرات قبل أن تنظر في المصحف. في «مراجعة الحفظ» حدّد عدد تكرار الآية والفاصل والسرعة، وردّد خلف القارئ.',
    actionLabel: 'مراجعة الحفظ',
    actionRoute: Routes.hifzReview,
  ),
  LearnMethod(
    title: 'استرجع من الذاكرة لا من النظر',
    body:
        'أصعب أنواع المراجعة هو الأنفع: اقرأ الآية ثم أخفِها وحاول استحضارها. في جلسة المراجعة ارفع مستوى إخفاء الكلمات تدريجياً.',
    actionLabel: 'جرّب إخفاء الكلمات',
    actionRoute: Routes.hifzReview,
  ),
  LearnMethod(
    title: 'راجع على فترات متباعدة',
    body:
        'المراجعة بعد يوم ثم ثلاثة ثم أسبوع تثبّت الحفظ أكثر من تكرارها في جلسة واحدة. التطبيق يجدول لك المراجعة بحسب تقييمك لنفسك.',
    actionLabel: 'تدريب الحفظ',
    actionRoute: Routes.hifzPractice,
  ),
  LearnMethod(
    title: 'اختبر نفسك في الآية التالية',
    body:
        'معرفة الآية التي تلي الآية تمنع التعثر عند الانتقال. جرّب اختبار «ما الآية التالية؟».',
    actionLabel: 'ابدأ الاختبار',
    actionRoute: Routes.hifzPractice,
  ),
  LearnMethod(
    title: 'اربط المتشابهات',
    body:
        'حين تتشابه آيتان، اكتب الفرق بينهما بكلمة أو كلمتين، وراجعهما معاً. الخلط عادة سببه المتشابه اللفظي.',
  ),
  LearnMethod(
    title: 'راجع قبل النوم',
    body:
        'مراجعة ما حفظت قبل النوم، ثم إعادتها صباحاً، تعين الذاكرة على تثبيته. ويفضّل كثير من الحفّاظ وقت الفجر للحفظ الجديد، فاختر وقتك المناسب.',
  ),
  LearnMethod(
    title: 'ورد صغير ثابت خير من ورد كبير متقطع',
    body:
        'آيتان كل يوم أفضل من صفحة مرة في الأسبوع. فعّل التذكير اليومي بمراجعة الحفظ لتبني العادة.',
    actionLabel: 'فعّل الورد اليومي',
    actionRoute: Routes.hifzPractice,
  ),
  LearnMethod(
    title: 'التزم مصحفاً واحداً',
    body:
        'الذاكرة البصرية تعين على الحفظ، فاحفظ من نسخة واحدة ليثبت موضع الآية في الصفحة.',
  ),
];

const List<LearnMethod> kUnderstandingMethods = [
  LearnMethod(
    title: 'اقرأ ببطء وبحضور',
    body:
        'اقرأ الآية مرتين: الأولى لتعرف ما تقول، والثانية لتتوقف عند الكلمة التي لفتتك. ﴿كِتَابٌ أَنزَلْنَاهُ إِلَيْكَ مُبَارَكٌ لِّيَدَّبَّرُوا آيَاتِهِ﴾ (ص ٢٩).',
  ),
  LearnMethod(
    title: 'اسأل الآية خمسة أسئلة',
    body:
        'ماذا تأمرني به؟ عمّ تنهاني؟ ما صفة الله التي ذُكرت؟ ما الوعد أو الوعيد؟ ما القصة أو المثل وما العبرة؟ إجابة سؤال واحد كفاية.',
  ),
  LearnMethod(
    title: 'ارجع للتفسير الميسّر',
    body:
        'إن أشكلت كلمة أو معنى، اقرأ التفسير الميسّر للآية في المصحف. شرحه مختصر وواضح.',
    actionLabel: 'افتح المصحف',
    actionRoute: Routes.home,
  ),
  LearnMethod(
    title: 'عبّر عنها بكلماتك',
    body:
        'اشرح معنى الآية لنفسك أو لغيرك بجملة بسيطة. ما لا تستطيع شرحه لم تفهمه بعد.',
  ),
  LearnMethod(
    title: 'اختر عملاً واحداً اليوم',
    body:
        'اخرج من كل آية بعمل صغير ممكن اليوم: ذكر أو صدقة أو كلمة طيبة أو ترك ذنب. الفهم الذي لا يتحول إلى عمل ينسى بسرعة.',
  ),
  LearnMethod(
    title: 'اختم بدعاء',
    body:
        'اسأل الله أن يفتح عليك فهم ما قرأت، وأن ينفعك به. الاستعانة بالله بداية كل فهم.',
  ),
];
