import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// كلمة من آية مع صوت نطقها المنفرد.
class QuranWord {
  const QuranWord({
    required this.position,
    required this.text,
    required this.transliteration,
    required this.audioUrl,
  });

  final int position;
  final String text;
  final String transliteration;
  final String audioUrl;

  Map<String, dynamic> toJson() => {
    'p': position,
    't': text,
    'tr': transliteration,
    'a': audioUrl,
  };

  factory QuranWord.fromJson(Map<String, dynamic> j) => QuranWord(
    position: j['p'] as int,
    text: j['t'] as String,
    transliteration: j['tr'] as String? ?? '',
    audioUrl: j['a'] as String,
  );
}

/// كلمات الآية بالصوت الفردي لكل كلمة (Quran.com API)، مع كاش محلي.
/// الصوت يُجلب من خادمهم؛ راجع شروط استخدامهم قبل النشر.
class WordAudioService {
  WordAudioService(this._prefs);

  final AppStorage _prefs;

  static const String _audioBase = 'https://audio.qurancdn.com/';

  /// يحلّل ردّ `verses/by_key` ويُبقي الكلمات الفعلية (دون علامة نهاية الآية).
  static List<QuranWord> parseWords(Map<String, dynamic> json) {
    final words = (json['verse']?['words'] as List?) ?? const [];
    final result = <QuranWord>[];
    for (final w in words.cast<Map<String, dynamic>>()) {
      final audio = w['audio_url'] as String?;
      if (w['char_type_name'] != 'word' || audio == null || audio.isEmpty) {
        continue;
      }
      result.add(
        QuranWord(
          position: w['position'] as int,
          text: (w['text_uthmani'] ?? w['text'] ?? '') as String,
          transliteration:
              ((w['transliteration'] as Map?)?['text'] ?? '') as String,
          audioUrl: audio.startsWith('http') ? audio : '$_audioBase$audio',
        ),
      );
    }
    return result;
  }

  Future<List<QuranWord>> words(int surahId, int ayah) async {
    final key = 'wbw_${surahId}_$ayah';
    final cached = _prefs.getString(key);
    if (cached != null) {
      try {
        return (jsonDecode(cached) as List)
            .map((e) => QuranWord.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        // كاش تالف: نعيد التحميل
      }
    }
    final uri = Uri.parse(
      'https://api.quran.com/api/v4/verses/by_key/$surahId:$ayah'
      '?language=ar&words=true&word_fields=audio_url,text_uthmani,transliteration',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('Failed to load words: ${response.statusCode}');
    }
    final list = parseWords(jsonDecode(utf8.decode(response.bodyBytes)));
    if (list.isNotEmpty) {
      await _prefs.setString(
        key,
        jsonEncode(list.map((w) => w.toJson()).toList()),
      );
    }
    return list;
  }
}
