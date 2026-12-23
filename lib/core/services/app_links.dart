import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';

/// روابط `murattel:///…` من اختصارات الأيقونة والويدجت والفقاعة.
class AppLinks {
  AppLinks._();

  static const _channel = MethodChannel('murattel/links');

  /// لا يُفتح إلا ما في هذه القائمة: الرابط قد يأتي من خارج التطبيق.
  static const _allowed = {
    Routes.assistant,
    Routes.mushafReader,
    Routes.azkarLibrary,
    Routes.prayerTimes,
    Routes.dhikrCompanion,
  };

  static String? routeFor(String? link) {
    final uri = link == null ? null : Uri.tryParse(link);
    if (uri == null || uri.scheme != 'murattel') return null;
    return _allowed.contains(uri.path) ? uri.path : null;
  }

  /// يفتح الرابط المنتظر إن وُجد. يُستدعى بعد ظهور الشاشة الرئيسية.
  static Future<void> openPending() async {
    try {
      final route = routeFor(await _channel.invokeMethod<String>('take'));
      if (route != null) await Get.toNamed(route);
    } on MissingPluginException {
      // المنصة لا ترسل روابط
    }
  }

  /// يستقبل الروابط والتطبيق مفتوح.
  static void listen(bool Function() isReady) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed' && isReady()) await openPending();
    });
  }
}
