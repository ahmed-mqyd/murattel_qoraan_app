import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// نص آيات السورة (رسم مبسّط) مع كاش محلي — نفس مفتاح الكاش الذي تستعمله
/// شاشة التسميع، فلا يُحمَّل النص مرتين.
class QuranTextService {
  QuranTextService(this._prefs);

  final AppStorage _prefs;

  Future<List<String>> surahAyahs(int surahId) async {
    final cacheKey = 'hifz_surah_text_simple_$surahId';
    final cached = _prefs.getString(cacheKey);
    if (cached != null) {
      try {
        return List<String>.from(jsonDecode(cached));
      } catch (_) {
        // كاش تالف: نعيد التحميل
      }
    }

    final url = Uri.parse(
      'https://api.alquran.cloud/v1/surah/$surahId/quran-simple',
    );
    final response = await http.get(url).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('Failed to load Quranic text: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final ayahs = (data['data']['ayahs'] as List)
        .map((a) => a['text'] as String)
        .toList();

    // الـ API يدمج البسملة في الآية الأولى لكل سورة عدا الفاتحة
    if (surahId != 1 && ayahs.isNotEmpty) {
      ayahs[0] = stripLeadingBasmala(ayahs[0]);
    }
    await _prefs.setString(cacheKey, jsonEncode(ayahs));
    return ayahs;
  }

  static String _normalize(String input) => input
      .replaceAll(
        RegExp(
          r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0640]',
        ),
        '',
      )
      .replaceAll('ٱ', 'ا');

  static String stripLeadingBasmala(String text) {
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.length < 5) return text;
    final head = words.take(4).map(_normalize).join(' ');
    if (head == 'بسم الله الرحمن الرحيم') {
      return words.sublist(4).join(' ');
    }
    return text;
  }
}
