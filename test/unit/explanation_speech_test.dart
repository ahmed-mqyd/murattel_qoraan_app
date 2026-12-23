import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/explanation_speech.dart';

void main() {
  test('الآيات المقتبسة داخل الشرح لا تُنطق آلياً', () {
    expect(
      ExplanationSpeech.withoutVerses('مثل قوله ﴿مَنْ آمَنَ﴾ في البقرة'),
      'مثل قوله في البقرة',
    );
  });
}
