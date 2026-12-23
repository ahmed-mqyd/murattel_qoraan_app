import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// التفسير الميسّر لسورة كاملة، مع كاش محلي يعمل بعد أول تحميل دون إنترنت.
class TafsirService {
  TafsirService._();

  static Future<List<String>> surah(int surahId) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/tafseer/ar.muyassar/surah_$surahId.json',
    );
    if (await file.exists()) return _parse(await file.readAsString());

    final response = await http
        .get(
          Uri.parse('https://api.alquran.cloud/v1/surah/$surahId/ar.muyassar'),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw HttpException('tafsir ${response.statusCode}');
    }
    final body = utf8.decode(response.bodyBytes);
    final texts = _parse(body); // لا يُحفظ رد غير صالح
    await file.parent.create(recursive: true);
    await file.writeAsString(body);
    return texts;
  }

  static List<String> _parse(String body) => [
    for (final ayah in jsonDecode(body)['data']['ayahs'] as List)
      ayah['text'] as String,
  ];
}
