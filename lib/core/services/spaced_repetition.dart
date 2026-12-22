import '../models/hifz_review_item.dart';

/// تقييم المستخدم لنفسه بعد مراجعة المقطع.
enum ReviewRating { forgot, hard, good, easy }

/// جدولة المراجعة بالتباعد (صيغة مبسّطة من SM-2) — منطق خالص بلا اعتماد على
/// فلاتر أو تخزين، فيسهل اختباره.
class SpacedRepetition {
  SpacedRepetition._();

  static const double minEase = 1.3;
  static const int maxIntervalDays = 180;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// يحسب حالة المقطع الجديدة بعد التقييم [rating] في يوم [today].
  static HifzReviewItem review(
    HifzReviewItem item,
    ReviewRating rating,
    DateTime today,
  ) {
    final base = dateOnly(today);
    var ease = item.ease;
    var reps = item.repetitions;
    int interval;

    switch (rating) {
      case ReviewRating.forgot:
        reps = 0;
        interval = 1;
        ease = _clampEase(ease - 0.2);
      case ReviewRating.hard:
        reps += 1;
        interval = _atLeast(1, (item.intervalDays * 1.2).round());
        ease = _clampEase(ease - 0.15);
      case ReviewRating.good:
        interval = _next(reps, item.intervalDays, ease, 1, 3, 1.0);
        reps += 1;
      case ReviewRating.easy:
        interval = _next(reps, item.intervalDays, ease, 3, 7, 1.3);
        reps += 1;
        ease = _clampEase(ease + 0.15);
    }

    interval = interval.clamp(1, maxIntervalDays);
    return item.copyWith(
      dueDate: base.add(Duration(days: interval)),
      intervalDays: interval,
      ease: ease,
      repetitions: reps,
    );
  }

  /// مستحق اليوم أو متأخر.
  static bool isDue(HifzReviewItem item, DateTime today) =>
      !item.dueDate.isAfter(dateOnly(today));

  static int _next(
    int reps,
    int previous,
    double ease,
    int first,
    int second,
    double bonus,
  ) {
    if (reps == 0) return first;
    if (reps == 1) return second;
    return (previous * ease * bonus).round();
  }

  static int _atLeast(int min, int value) => value < min ? min : value;

  static double _clampEase(double v) => v < minEase ? minEase : v;
}
