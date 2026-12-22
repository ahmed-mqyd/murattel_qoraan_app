import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stores and reads every value type', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final s = await AppStorage.create(migrateLegacy: false);
    await s.setString('a', 'x:y');
    await s.setInt('b', 7);
    await s.setDouble('c', 1.5);
    await s.setBool('d', false);
    await s.setStringList('e', ['1', '2']);
    expect(s.getString('a'), 'x:y');
    expect(s.getInt('b'), 7);
    expect(s.getDouble('c'), 1.5);
    expect(s.getBool('d'), false);
    expect(s.getStringList('e'), ['1', '2']);
    expect(s.getInt('a'), isNull); // نوع مختلف لا يُفسَّر
    await s.remove('b');
    expect(s.containsKey('b'), isFalse);
  });

  test('values survive a restart (persisted in secure storage)', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = await AppStorage.create(migrateLegacy: false);
    await first.setInt('streak', 12);
    final second = await AppStorage.create(migrateLegacy: false);
    expect(second.getInt('streak'), 12);
  });

  test('migrates legacy SharedPreferences once and clears them', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'name': 'مرتل',
      'count': 5,
      'dark': true,
      'ratio': 0.5,
      'list': ['a', 'b'],
    });
    final s = await AppStorage.create();
    expect(s.getString('name'), 'مرتل');
    expect(s.getInt('count'), 5);
    expect(s.getBool('dark'), true);
    expect(s.getDouble('ratio'), 0.5);
    expect(s.getStringList('list'), ['a', 'b']);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);

    // الإقلاع التالي لا ينسخ من جديد ولا يكتب فوق القيم الجديدة
    await s.setInt('count', 9);
    SharedPreferences.setMockInitialValues({'count': 1});
    final again = await AppStorage.create();
    expect(again.getInt('count'), 9);
    expect(again.getKeys(), isNot(contains('__migrated_from_shared_prefs_v1')));
  });
}
