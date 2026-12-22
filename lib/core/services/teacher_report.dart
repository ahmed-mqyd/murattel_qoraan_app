import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/hifz_progress.dart';

/// يصوغ تقريراً نصياً قصيراً بتقدّم الحفظ ليُرسَل إلى معلّم أو شيخ.
/// نص عادي بلا خادم، والاسم اختياري ولا يُحفظ.
class TeacherReport {
  const TeacherReport._();

  static const _digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  static String ar(int n) =>
      n.toString().split('').map((c) => _digits[int.parse(c)]).join();

  /// أقصى عدد سور تُعدَّد تفصيلاً (الباقي يُلخَّص).
  static const int maxSurahLines = 15;

  /// معامل السهولة تحته يعني أن المقطع تعثّر فيه المستخدم في المراجعة.
  static const double weakEase = 2.3;
  static const int maxWeak = 3;

  static String build({
    required DateTime now,
    required List<HifzReviewItem> items,
    required int streak,
    required int totalVersesRead,
    required int hifzSessions,
    required double bestScorePercent,
    String? studentName,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final progress = HifzProgress.bySurah(items);
    final totalAyahs = progress.fold<int>(0, (s, p) => s + p.memorized);
    final overdue = items.where((i) => i.dueDate.isBefore(today)).length;
    final weak =
        items.where((i) => i.repetitions > 0 && i.ease < weakEase).toList()
          ..sort((a, b) => a.ease.compareTo(b.ease));

    final b = StringBuffer()
      ..writeln('تقرير الحفظ — مرتل القرآن')
      ..writeln('التاريخ: ${ar(now.day)}/${ar(now.month)}/${ar(now.year)}');
    final name = studentName?.trim() ?? '';
    if (name.isNotEmpty) b.writeln('الطالب: $name');
    b.writeln();

    if (items.isEmpty) {
      b.writeln('لم يُضَف مقطع إلى المراجعة بعد.');
    } else {
      b
        ..writeln(
          'المحفوظ في المراجعة: ${ar(totalAyahs)} آية في ${ar(progress.length)} سورة',
        )
        ..writeln();
      for (final p in progress.take(maxSurahLines)) {
        final pct = (p.ratio * 100).round();
        b.writeln(
          '• ${SurahMetas.byId(p.surahId).arabicName}: ${ar(p.memorized)} من ${ar(p.total)} (${ar(pct)}٪)',
        );
      }
      if (progress.length > maxSurahLines) {
        b.writeln('… و${ar(progress.length - maxSurahLines)} سور أخرى');
      }
      b.writeln();
      b.writeln(
        overdue == 0
            ? 'المراجعة: لا مقاطع متأخرة عن موعدها.'
            : 'المراجعة: ${ar(overdue)} مقطعاً متأخراً عن موعده.',
      );
      if (weak.isNotEmpty) {
        b.writeln('مقاطع تحتاج مزيداً من المراجعة:');
        for (final w in weak.take(maxWeak)) {
          b.writeln(
            '• ${SurahMetas.byId(w.surahId).arabicName} (${ar(w.startAyah)}–${ar(w.endAyah)})',
          );
        }
      }
    }

    b.writeln();
    if (streak > 0) b.writeln('المواظبة: ${ar(streak)} يوماً متتالياً');
    if (totalVersesRead > 0) {
      b.writeln('آيات قُرئت في التطبيق: ${ar(totalVersesRead)}');
    }
    if (hifzSessions > 0) {
      b.write('جلسات التسميع: ${ar(hifzSessions)}');
      if (bestScorePercent > 0) {
        b.write(' — أعلى نتيجة ${ar(bestScorePercent.round())}٪');
      }
      b.writeln();
    }
    b.writeln();
    b.write('أُنشئ من تطبيق مرتل القرآن');
    return b.toString();
  }
}
