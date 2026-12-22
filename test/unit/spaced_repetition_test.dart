import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/services/quran_text_service.dart';
import 'package:murattel_qoraan_app/core/services/spaced_repetition.dart';
import 'package:murattel_qoraan_app/screens/hifz_review_screen/controller/hifz_review_controller.dart';

void main() {
  final today = DateTime(2026, 12, 19, 15, 30);
  final fresh = HifzReviewItem(
    surahId: 1,
    startAyah: 1,
    endAyah: 7,
    dueDate: DateTime(2026, 12, 19),
  );

  test('good: 1 day, then 3 days, then interval x ease', () {
    final a = SpacedRepetition.review(fresh, ReviewRating.good, today);
    expect(a.intervalDays, 1);
    expect(a.dueDate, DateTime(2026, 12, 20));
    final b = SpacedRepetition.review(a, ReviewRating.good, today);
    expect(b.intervalDays, 3);
    final c = SpacedRepetition.review(b, ReviewRating.good, today);
    expect(c.intervalDays, (3 * 2.5).round());
    expect(c.repetitions, 3);
  });

  test('easy grows faster than good and raises ease', () {
    final good = SpacedRepetition.review(fresh, ReviewRating.good, today);
    final easy = SpacedRepetition.review(fresh, ReviewRating.easy, today);
    expect(easy.intervalDays, greaterThan(good.intervalDays));
    expect(easy.ease, greaterThan(fresh.ease));
  });

  test('forgot resets repetitions, lowers ease, due tomorrow', () {
    final learned = fresh.copyWith(
      repetitions: 4,
      intervalDays: 20,
      ease: 1.35,
    );
    final r = SpacedRepetition.review(learned, ReviewRating.forgot, today);
    expect(r.repetitions, 0);
    expect(r.intervalDays, 1);
    expect(r.ease, SpacedRepetition.minEase);
    expect(r.dueDate, DateTime(2026, 12, 20));
  });

  test('hard never drops below one day and interval is capped', () {
    final h = SpacedRepetition.review(fresh, ReviewRating.hard, today);
    expect(h.intervalDays, 1);
    final huge = fresh.copyWith(repetitions: 9, intervalDays: 170);
    final e = SpacedRepetition.review(huge, ReviewRating.easy, today);
    expect(e.intervalDays, SpacedRepetition.maxIntervalDays);
  });

  test('isDue ignores time of day', () {
    expect(SpacedRepetition.isDue(fresh, today), isTrue);
    final tomorrow = fresh.copyWith(dueDate: DateTime(2026, 12, 20));
    expect(SpacedRepetition.isDue(tomorrow, today), isFalse);
  });

  test('item JSON round trip', () {
    final item = SpacedRepetition.review(fresh, ReviewRating.good, today);
    final back = HifzReviewItem.fromJson(item.toJson());
    expect(back.id, item.id);
    expect(back.dueDate, item.dueDate);
    expect(back.intervalDays, item.intervalDays);
  });

  test('stripLeadingBasmala removes only the opening basmala', () {
    const text = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ق وَٱلْقُرْءَانِ';
    expect(QuranTextService.stripLeadingBasmala(text), 'ق وَٱلْقُرْءَانِ');
    const plain = 'قُلْ هُوَ ٱللَّهُ أَحَدٌ';
    expect(QuranTextService.stripLeadingBasmala(plain), plain);
  });

  test('buildPlaylist repeats each ayah then the whole passage', () {
    final list = HifzReviewController.buildPlaylist(
      surahId: 112,
      start: 1,
      end: 3,
      each: 2,
      passage: 2,
    );
    expect(list.map((e) => e.ayahInSurah).toList(), [
      1, 1, 2, 2, 3, 3, //
      1, 1, 2, 2, 3, 3,
    ]);
    expect(list.every((e) => e.surahId == 112), isTrue);
  });

  test('buildPlaylist is capped', () {
    final list = HifzReviewController.buildPlaylist(
      surahId: 2,
      start: 1,
      end: 286,
      each: 20,
      passage: 5,
    );
    expect(list.length, 400);
  });
}
