import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'assistant_parser.dart';

/// موضع آية في المصحف المضمَّن.
typedef AyahHit = ({int surahId, int ayah, String text});

/// البحث في `assets/quran.json` وتحديد بداية صفحة أو جزء.
class QuranIndex {
  QuranIndex(this._surahs);

  final List<dynamic> _surahs;

  static Future<QuranIndex> load() async => QuranIndex(
    jsonDecode(await rootBundle.loadString('assets/quran.json'))
        as List<dynamic>,
  );

  /// هيكل للمقارنة يتجاهل ما يختلف بين الإملاء المعتاد والرسم العثماني:
  /// التشكيل، والألِفات والهمزات، والمسافات («يَٰمُوسَىٰ» = يا موسى)، وتكرار
  /// الحرف («ٱلَّيْلِ» = الليل، «ٱلنَّبِيِّۦنَ» = النبيين).
  static String skeleton(String input) {
    final s = input
        // ياء صغيرة في وسط الكلمة (إِبْرَٰهِۦمَ) هي ياء في الإملاء
        .replaceAll(RegExp('\u06E6(?=[\u064B-\u0652]*[\u0621-\u064A])'), 'ي')
        // همزة فوق نبرة أو واو تُكتب في الإملاء ئ أو ؤ
        .replaceAll(RegExp('[ىيو]\u0654'), '')
        .replaceAll('و\u0670', 'ا')
        .replaceAll('ى\u0670', 'ي')
        .replaceAll(RegExp('[ءؤئ]'), '');
    return AssistantParser.normalize(s)
        .replaceAll(RegExp(r'[ا\s]'), '')
        .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  }

  /// هل يطابق اسم السورة المشكول ما كتبه المستخدم (بلا تشكيل، مع «سورة»
  /// أو دونها)؟
  static bool matchesSurahName(String name, String query) {
    final needle = AssistantParser.normalize(
      query,
    ).replaceFirst(RegExp(r'^سوره\s*'), '');
    return needle.isNotEmpty &&
        AssistantParser.normalize(name).contains(needle);
  }

  List<AyahHit> search(String query, {int limit = 50}) {
    final needle = skeleton(query);
    if (needle.length < 2) return const [];
    final hits = <AyahHit>[];
    for (final surah in _surahs) {
      for (final ayah in surah['ayahs'] as List) {
        final text = ayah['text'] as String;
        if (!skeleton(text).contains(needle)) continue;
        hits.add((
          surahId: surah['number'] as int,
          ayah: ayah['numberInSurah'] as int,
          text: text,
        ));
        if (hits.length == limit) return hits;
      }
    }
    return hits;
  }

  /// أول آية في الصفحة أو الجزء، أو null إن كان الرقم خارج المصحف.
  AyahHit? firstAyah({int? page, int? juz}) {
    for (final surah in _surahs) {
      for (final ayah in surah['ayahs'] as List) {
        if ((page != null && ayah['page'] == page) ||
            (juz != null && ayah['juz'] == juz)) {
          return (
            surahId: surah['number'] as int,
            ayah: ayah['numberInSurah'] as int,
            text: ayah['text'] as String,
          );
        }
      }
    }
    return null;
  }
}
