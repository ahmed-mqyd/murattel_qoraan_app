import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/backup_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppStorage> fresh() async {
    FlutterSecureStorage.setMockInitialValues({});
    return AppStorage.create(migrateLegacy: false);
  }

  test(
    'export keeps progress, drops caches and device-specific keys',
    () async {
      final s = await fresh();
      await s.setInt('suluk_streak', 5);
      await s.setStringList('mushaf_favorites_list', ['1', '2']);
      await s.setString('hifz_surah_text_simple_1', 'نص مخزّن');
      await s.setString('prayer_calendar_v2', '{}');
      await s.setDouble('cached_latitude', 31.5);
      await s.setString('api_token_x', 'secret');

      final result = BackupService.parse(BackupService(s).export());
      expect(result.isOk, isTrue);
      expect(
        result.items.keys,
        containsAll(['suluk_streak', 'mushaf_favorites_list']),
      );
      expect(result.items.keys, isNot(contains('hifz_surah_text_simple_1')));
      expect(result.items.keys, isNot(contains('prayer_calendar_v2')));
      expect(result.items.keys, isNot(contains('cached_latitude')));
      expect(result.items.keys, isNot(contains('api_token_x')));
    },
  );

  test('restore into a fresh storage reproduces typed values', () async {
    final a = await fresh();
    await a.setInt('suluk_streak', 7);
    await a.setBool('khatmah_is_active', true);
    await a.setDouble('hifz_review_speed', 1.25);
    await a.setStringList('unlocked_badges', ['streak_3']);
    await a.setString('hifz_review_items', '[{"x":"عربي"}]');
    final text = BackupService(a).export();

    final b = await fresh();
    final parsed = BackupService.parse(text);
    expect(await BackupService(b).restore(parsed), 5);
    expect(b.getInt('suluk_streak'), 7);
    expect(b.getBool('khatmah_is_active'), true);
    expect(b.getDouble('hifz_review_speed'), 1.25);
    expect(b.getStringList('unlocked_badges'), ['streak_3']);
    expect(b.getString('hifz_review_items'), '[{"x":"عربي"}]');
  });

  test('rejects garbage, foreign json, and newer versions', () {
    expect(BackupService.parse('hello').isOk, isFalse);
    expect(BackupService.parse('{"a":1}').isOk, isFalse);
    expect(
      BackupService.parse(
        '{"format":"murattel-backup","version":99,"items":{}}',
      ).isOk,
      isFalse,
    );
  });

  test('import ignores malformed raw values', () async {
    final s = await fresh();
    final n = await s.importRaw({'good': 'i:3', 'bad': 'no-prefix'});
    expect(n, 1);
    expect(s.getInt('good'), 3);
    expect(s.containsKey('bad'), isFalse);
  });
}
