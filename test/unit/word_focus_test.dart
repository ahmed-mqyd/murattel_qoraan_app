import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/word_audio_service.dart';
import 'package:murattel_qoraan_app/screens/hifz_review_screen/controller/word_practice_controller.dart';

QuranWord w(int p, String t) =>
    QuranWord(position: p, text: t, transliteration: '', audioUrl: '');

void main() {
  final words = [w(1, 'قُلْ'), w(2, 'هُوَ'), w(3, 'ٱللَّهُ'), w(4, 'أَحَدٌ')];

  test('finds the word ignoring tashkeel and alef forms', () {
    expect(WordPracticeController.focusIndex(words, 'الله', null), 2);
    expect(WordPracticeController.focusIndex(words, 'أحد', 4), 3);
  });

  test('repeated word picks the one nearest the hint', () {
    final rep = [w(1, 'ٱللَّهُ'), w(2, 'قُلْ'), w(3, 'ٱللَّهُ')];
    expect(WordPracticeController.focusIndex(rep, 'الله', 3), 2);
    expect(WordPracticeController.focusIndex(rep, 'الله', 1), 0);
  });

  test('unknown or absent focus falls back to the first word', () {
    expect(WordPracticeController.focusIndex(words, 'غيرها', 2), 0);
    expect(WordPracticeController.focusIndex(words, null, null), 0);
    expect(WordPracticeController.focusIndex(const [], 'الله', 1), 0);
  });
}
