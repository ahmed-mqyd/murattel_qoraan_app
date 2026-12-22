import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/word_audio_service.dart';

void main() {
  test('parseWords keeps real words, drops end marker, absolutizes audio', () {
    final words = WordAudioService.parseWords({
      'verse': {
        'words': [
          {
            'position': 1,
            'text_uthmani': 'ٱلْحَمْدُ',
            'audio_url': 'wbw/001_002_001.mp3',
            'char_type_name': 'word',
            'transliteration': {'text': 'alhamdu'},
          },
          {
            'position': 2,
            'text_uthmani': '٢',
            'audio_url': null,
            'char_type_name': 'end',
          },
        ],
      },
    });
    expect(words.length, 1);
    expect(
      words.first.audioUrl,
      'https://audio.qurancdn.com/wbw/001_002_001.mp3',
    );
    expect(words.first.transliteration, 'alhamdu');
  });
}
