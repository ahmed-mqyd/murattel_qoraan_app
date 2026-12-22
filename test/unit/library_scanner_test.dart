import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/models/reciter.dart';
import 'package:murattel_qoraan_app/core/services/library_scanner.dart';

void main() {
  test('only complete surahs are listed, with ordered files', () {
    final ayahReciter = Reciters.all.firstWhere((r) => !r.isFullSurah);
    // الفاتحة كاملة (١–٧)، وآيتان فقط من البقرة
    final names = {for (var g = 1; g <= 9; g++) '$g.mp3'};
    final tracks = LibraryScanner.tracksFor(ayahReciter, names, '/d');
    expect(tracks.map((t) => t.surahId), [1]);
    expect(tracks.single.files, [for (var g = 1; g <= 7; g++) '/d/$g.mp3']);
  });

  test('empty folder gives nothing', () {
    expect(LibraryScanner.tracksFor(Reciters.all.first, {}, '/d'), isEmpty);
  });
}
