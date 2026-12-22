import 'dart:io';

import 'package:murattel_qoraan_app/core/models/reciter.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/services/audio_download_service.dart';
import 'package:path_provider/path_provider.dart';

/// سورة محمّلة كاملة لقارئ معيّن، بمسارات ملفاتها بالترتيب.
class LibraryTrack {
  const LibraryTrack({
    required this.reciter,
    required this.surahId,
    required this.files,
  });

  final Reciter reciter;
  final int surahId;
  final List<String> files;

  String get title => 'سورة ${SurahMetas.byId(surahId).arabicName}';
  String get key => '${reciter.audioId}:$surahId';
}

/// مسح ملفات كل القرّاء على الجهاز (دون شبكة).
class LibraryScanner {
  const LibraryScanner._();

  /// السور المكتملة من [names] (أسماء ملفات قارئ واحد) — دالة نقية.
  static List<LibraryTrack> tracksFor(
    Reciter reciter,
    Set<String> names,
    String directory,
  ) {
    if (names.isEmpty) return const [];
    final tracks = <LibraryTrack>[];
    for (var id = 1; id <= 114; id++) {
      final state = AudioDownloadService.surahState(reciter, id, names);
      if (state != SurahDownloadState.downloaded) continue;
      final List<String> files;
      if (reciter.isFullSurah) {
        files = ['$directory/surah_$id.mp3'];
      } else {
        final start = SurahMetas.globalAyahStart(id);
        files = [
          for (var g = start; g < start + SurahMetas.byId(id).verseCount; g++)
            '$directory/$g.mp3',
        ];
      }
      tracks.add(LibraryTrack(reciter: reciter, surahId: id, files: files));
    }
    return tracks;
  }

  static Future<List<LibraryTrack>> scan() async {
    final documents = await getApplicationDocumentsDirectory();
    final result = <LibraryTrack>[];
    for (final reciter in Reciters.all) {
      final dir = '${documents.path}/audio/${reciter.audioId}';
      if (!await Directory(dir).exists()) continue;
      final names = await AudioDownloadService.existingFileNames(reciter);
      result.addAll(tracksFor(reciter, names, dir));
    }
    result.sort((a, b) {
      final bySurah = a.surahId.compareTo(b.surahId);
      return bySurah != 0
          ? bySurah
          : a.reciter.arabicName.compareTo(b.reciter.arabicName);
    });
    return result;
  }
}
