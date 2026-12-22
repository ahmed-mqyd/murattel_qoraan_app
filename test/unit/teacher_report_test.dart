import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/services/teacher_report.dart';

void main() {
  final now = DateTime(2026, 12, 21, 10);

  HifzReviewItem item(
    int s,
    int a,
    int b, {
    DateTime? due,
    double ease = 2.5,
    int reps = 1,
  }) => HifzReviewItem(
    surahId: s,
    startAyah: a,
    endAyah: b,
    dueDate: due ?? DateTime(2026, 12, 30),
    ease: ease,
    repetitions: reps,
  );

  String report(List<HifzReviewItem> items, {String? name}) =>
      TeacherReport.build(
        now: now,
        items: items,
        streak: 5,
        totalVersesRead: 120,
        hifzSessions: 3,
        bestScorePercent: 87.4,
        studentName: name,
      );

  test('empty progress says so and omits review sections', () {
    final r = report([]);
    expect(r, contains('لم يُضَف مقطع'));
    expect(r, isNot(contains('المحفوظ في المراجعة')));
    expect(r, contains('٢١/١٢/٢٠٢٦'));
  });

  test('counts ayahs once across overlapping ranges and shows percent', () {
    final r = report([item(112, 1, 3), item(112, 2, 4)]); // الإخلاص كاملة
    expect(r, contains('٤ آية في ١ سورة'));
    expect(r, contains('٤ من ٤ (١٠٠٪)'));
  });

  test('overdue and weak items are reported', () {
    final r = report([
      item(112, 1, 4, due: DateTime(2026, 12, 20)),
      item(113, 1, 5, ease: 1.6),
    ]);
    expect(r, contains('١ مقطعاً متأخراً'));
    expect(r, contains('مقاطع تحتاج مزيداً من المراجعة'));
  });

  test('no overdue gives the positive line; new items are not called weak', () {
    final r = report([item(112, 1, 4, ease: 1.3, reps: 0)]);
    expect(r, contains('لا مقاطع متأخرة'));
    expect(r, isNot(contains('تحتاج مزيداً')));
  });

  test('name is optional and trimmed; stats lines appear', () {
    expect(report([], name: '  أحمد '), contains('الطالب: أحمد'));
    expect(report([]), isNot(contains('الطالب')));
    final r = report([]);
    expect(r, contains('٥ يوماً متتالياً'));
    expect(r, contains('أعلى نتيجة ٨٧٪'));
  });
}
