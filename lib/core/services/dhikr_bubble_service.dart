import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';

/// فقاعة «رفيق الذكر» العائمة فوق التطبيقات (Android فقط).
/// الإظهار يتم بعد موافقة المستخدم الصريحة وإذن «الظهور فوق التطبيقات».
class DhikrBubbleService {
  DhikrBubbleService(this._storage);

  final AppStorage _storage;

  static const String enabledKey = 'dhikr_bubble_enabled';
  static const String sideKey = 'dhikr_bubble_side'; // right | left

  static const int bubbleSize = 64;
  static const int cardWidth = 300;
  static const int cardHeight = 330;

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  bool get enabled => _storage.getBool(enabledKey) ?? false;
  bool get onRight => (_storage.getString(sideKey) ?? 'right') == 'right';

  Future<void> setSide({required bool right}) async {
    await _storage.setString(sideKey, right ? 'right' : 'left');
    if (enabled && await FlutterOverlayWindow.isActive()) {
      await hide();
      await show();
    }
  }

  /// يفعّل الفقاعة: يطلب الإذن إن لزم. يرجع false إن رفض المستخدم.
  Future<bool> enable() async {
    if (!isSupported) return false;
    var granted = await FlutterOverlayWindow.isPermissionGranted();
    if (!granted) {
      granted = await FlutterOverlayWindow.requestPermission() ?? false;
    }
    if (!granted) return false;
    await _storage.setBool(enabledKey, true);
    await show();
    return true;
  }

  Future<void> disable() async {
    await _storage.setBool(enabledKey, false);
    await hide();
  }

  Future<void> show() async {
    if (await FlutterOverlayWindow.isActive()) return;
    await FlutterOverlayWindow.showOverlay(
      width: bubbleSize,
      height: bubbleSize,
      alignment: onRight
          ? OverlayAlignment.centerRight
          : OverlayAlignment.centerLeft,
      enableDrag: true,
      positionGravity: PositionGravity.auto,
      overlayTitle: 'رفيق الذكر',
      overlayContent: 'الفقاعة تعمل — اضغط عليها لذكر جديد',
    );
  }

  Future<void> hide() async {
    if (await FlutterOverlayWindow.isActive()) {
      await FlutterOverlayWindow.closeOverlay();
    }
  }

  /// عند فتح التطبيق: أعد إظهار الفقاعة إن كانت مفعّلة والإذن قائم.
  Future<void> restoreIfEnabled() async {
    if (!isSupported || !enabled) return;
    try {
      if (await FlutterOverlayWindow.isPermissionGranted()) {
        await show();
      } else {
        await _storage.setBool(enabledKey, false);
      }
    } catch (e) {
      debugPrint('DhikrBubble: تعذّر الاستعادة: $e');
    }
  }
}
