import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// سلسلة الأيام المتتالية (تُعرض في شاشة السلوك وتفتح الأوسمة). منطق واحد
/// تشترك فيه كل الأنشطة: قراءة المصحف، التسميع، مراجعة الحفظ، الاختبار.
class StreakService {
  StreakService(this._prefs);

  static const String streakKey = 'suluk_streak';
  static const String lastDateKey = 'suluk_last_read_date';

  final AppStorage _prefs;

  int get current => _prefs.getInt(streakKey) ?? 0;

  static String _dayKey(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().split('T')[0];

  /// يسجّل نشاط اليوم: نفس اليوم لا يغيّر شيئاً، اليوم التالي يزيد السلسلة،
  /// والفجوة (أكثر من يوم) تبدأ سلسلة جديدة من ١. يعيد قيمة السلسلة.
  int record([DateTime? now]) {
    final today = _dayKey(now ?? DateTime.now());
    final last = _prefs.getString(lastDateKey);
    final streak = current;

    if (last == null) {
      _prefs.setInt(streakKey, 1);
      _prefs.setString(lastDateKey, today);
      return 1;
    }
    if (last == today) return streak == 0 ? 1 : streak;

    final diff = DateTime.parse(today).difference(DateTime.parse(last)).inDays;
    final next = diff == 1 ? streak + 1 : 1;
    // diff < 1 (ساعة الجهاز رجعت للوراء): لا نغيّر شيئاً
    if (diff < 1) return streak;
    _prefs.setInt(streakKey, next);
    _prefs.setString(lastDateKey, today);
    return next;
  }
}
