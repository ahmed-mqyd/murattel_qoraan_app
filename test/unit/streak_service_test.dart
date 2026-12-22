import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/services/streak_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<StreakService> fresh() async {
    FlutterSecureStorage.setMockInitialValues({});
    return StreakService(await AppStorage.create(migrateLegacy: false));
  }

  test('first activity starts at 1, same day does not increase', () async {
    final s = await fresh();
    expect(s.record(DateTime(2026, 12, 20, 8)), 1);
    expect(s.record(DateTime(2026, 12, 20, 22)), 1);
  });

  test('consecutive days increase, a gap resets to 1', () async {
    final s = await fresh();
    s.record(DateTime(2026, 12, 20));
    expect(s.record(DateTime(2026, 12, 21)), 2);
    expect(s.record(DateTime(2026, 12, 22)), 3);
    expect(s.record(DateTime(2026, 12, 25)), 1);
    expect(s.current, 1);
  });

  test('clock moving backwards does not change the streak', () async {
    final s = await fresh();
    s.record(DateTime(2026, 12, 20));
    s.record(DateTime(2026, 12, 21));
    expect(s.record(DateTime(2026, 12, 19)), 2);
  });
}
