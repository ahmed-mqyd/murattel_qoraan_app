import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:murattel_qoraan_app/core/data/daily_ayah_data.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/quran_text_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// آية اليوم مع تفسيرها الميسّر (إن توفر).
class DailyAyah {
  const DailyAyah({
    required this.ref,
    required this.text,
    required this.tafsir,
  });

  final DailyAyahRef ref;
  final String text;
  final String? tafsir;

  String get surahName => SurahMetas.byId(ref.surahId).arabicName;
}

class DailyAyahService {
  DailyAyahService(this._prefs);

  final AppStorage _prefs;

  /// آية اليوم بحسب التاريخ: تتبدل يومياً وتتكرر بعد دورة القائمة.
  static DailyAyahRef forDate(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final days = day.difference(DateTime.utc(1970)).inDays;
    return kDailyAyahs[days % kDailyAyahs.length];
  }

  /// يستخرج نص التفسير من ردّ `ayah/{ref}/ar.muyassar`.
  static String? parseTafsir(Map<String, dynamic> json) {
    final text = json['data']?['text'];
    return text is String && text.trim().isNotEmpty ? text.trim() : null;
  }

  Future<DailyAyah> load(DateTime date) async {
    final ref = forDate(date);
    final ayahs = await QuranTextService(_prefs).surahAyahs(ref.surahId);
    final text = ayahs[ref.ayah - 1];
    return DailyAyah(ref: ref, text: text, tafsir: await _tafsir(ref));
  }

  Future<String?> _tafsir(DailyAyahRef ref) async {
    final key = 'daily_tafsir_${ref.surahId}_${ref.ayah}';
    final cached = _prefs.getString(key);
    if (cached != null) return cached;
    try {
      final response = await http
          .get(
            Uri.parse(
              'https://api.alquran.cloud/v1/ayah/${ref.surahId}:${ref.ayah}/ar.muyassar',
            ),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      final tafsir = parseTafsir(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
      if (tafsir != null) await _prefs.setString(key, tafsir);
      return tafsir;
    } catch (_) {
      return null; // التفسير اختياري؛ تُعرض الآية دونه عند انقطاع الشبكة
    }
  }
}
