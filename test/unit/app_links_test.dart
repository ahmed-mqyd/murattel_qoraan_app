import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/app_links.dart';

void main() {
  test('روابط الاختصارات والويدجت تفتح شاشاتها', () {
    expect(AppLinks.routeFor('murattel:///assistant'), Routes.assistant);
    expect(AppLinks.routeFor('murattel:///mushaf-reader'), Routes.mushafReader);
    expect(
      AppLinks.routeFor('murattel:///dhikr-companion'),
      Routes.dhikrCompanion,
    );
  });

  test('ما خارج القائمة أو بمخطط آخر لا يُفتح', () {
    expect(AppLinks.routeFor('murattel:///backup'), isNull);
    expect(AppLinks.routeFor('https://example.com/assistant'), isNull);
    expect(AppLinks.routeFor(null), isNull);
  });
}
