/// أقسام صفحة «ساهم». القسم الفارغ لا يظهر في الشاشة.
enum AidCategory {
  gaza('دعم غزة', 'جهات إغاثة موثوقة يتم التبرع عبر مواقعها الرسمية.'),
  orphan('كفالة يتيم', 'برامج كفالة تديرها جهات مرخّصة.'),
  family('دعم عائلة من غزة', 'حملات عبر جهات موثّقة فقط، لا حملات أفراد.'),
  app('دعم التطبيق', 'يساعد على استمرار تطوير مرتل القرآن وتغطية تكاليفه.'),
  ideas('شاركنا أفكارك', 'اقتراحات لتطوير التسميع والحفظ والتطبيق عموماً.');

  const AidCategory(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

/// جهة أو رابط يفتحه التطبيق في المتصفح. التطبيق لا يجمع أي أموال.
class AidOrg {
  const AidOrg({
    required this.name,
    required this.description,
    required this.url,
    this.category = AidCategory.gaza,
  });
  final String name;
  final String description;
  final String url;
  final AidCategory category;
}

/// قائمة الجهات — عدّلها هنا فقط. تحقق من كل رابط قبل النشر.
const List<AidOrg> kGazaAidOrgs = [
  AidOrg(
    name: 'الهلال الأحمر الفلسطيني',
    description: 'الإسعاف والإغاثة الطبية والإنسانية داخل فلسطين.',
    url: 'https://www.palestinercs.org/ar',
  ),
  AidOrg(
    name: 'اللجنة الدولية للصليب الأحمر',
    description: 'مساعدات إنسانية وحماية المدنيين والمرافق الصحية.',
    url: 'https://www.icrc.org/ar',
  ),
  AidOrg(
    name: 'الأونروا',
    description: 'وكالة الأمم المتحدة لإغاثة وتشغيل اللاجئين الفلسطينيين.',
    url: 'https://www.unrwa.org',
  ),
  AidOrg(
    name: 'أطباء بلا حدود',
    description: 'رعاية طبية طارئة للمصابين والمرضى.',
    url: 'https://www.msf.org',
  ),
  AidOrg(
    name: 'اليونيسف',
    description: 'دعم الأطفال: الغذاء والمياه والصحة.',
    url: 'https://www.unicef.org',
  ),
];
