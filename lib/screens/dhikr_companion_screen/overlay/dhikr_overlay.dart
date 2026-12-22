import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_bubble_service.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_companion.dart';
import 'package:murattel_qoraan_app/core/services/spoken_reminder_service.dart';
import 'package:murattel_qoraan_app/core/storage/app_storage.dart';
import 'package:url_launcher/url_launcher.dart';

/// واجهة الفقاعة العائمة. تعمل في محرّك Flutter مستقل عن التطبيق،
/// فلا تعتمد على GetX ولا على إعدادات الثيم؛ ألوانها ثابتة من هوية مرتل.
class DhikrOverlay extends StatefulWidget {
  const DhikrOverlay({super.key});

  @override
  State<DhikrOverlay> createState() => _DhikrOverlayState();
}

class _DhikrOverlayState extends State<DhikrOverlay> {
  static const _green = Color(0xFF003527);
  static const _gold = Color(0xFFC9A24A);
  static const _cream = Color(0xFFFBF6EA);

  final _random = Random();
  AppStorage? _storage;
  DhikrItem? _item;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Set<String>? keys;
    try {
      _storage = await AppStorage.create();
      final enabled = SpokenReminderService(_storage!).enabledKeys;
      keys = enabled.isEmpty ? null : enabled;
    } catch (_) {
      keys = null;
    }
    _next(keys);
  }

  void _next([Set<String>? keys]) {
    setState(() {
      _item = DhikrCompanion.pick(
        random: _random,
        onlyKeys: keys,
        exclude: _item,
      );
    });
  }

  Future<void> _expand() async {
    await FlutterOverlayWindow.resizeOverlay(
      DhikrBubbleService.cardWidth,
      DhikrBubbleService.cardHeight,
      true,
    );
    setState(() => _expanded = true);
  }

  Future<void> _collapse() async {
    await FlutterOverlayWindow.resizeOverlay(
      DhikrBubbleService.bubbleSize,
      DhikrBubbleService.bubbleSize,
      true,
    );
    setState(() => _expanded = false);
  }

  /// إخفاء الفقاعة نهائياً (يُحفظ كإيقاف حتى يعيد المستخدم تفعيلها).
  Future<void> _dismiss() async {
    try {
      await _storage?.setBool(DhikrBubbleService.enabledKey, false);
    } catch (_) {}
    await FlutterOverlayWindow.closeOverlay();
  }

  Future<void> _openApp() async {
    await launchUrl(
      Uri.parse('murattel:///dhikr-companion'),
      mode: LaunchMode.externalApplication,
    );
    await _collapse();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Material(
        color: Colors.transparent,
        child: _expanded ? _card() : _bubble(),
      ),
    );
  }

  Widget _bubble() {
    return GestureDetector(
      onTap: _expand,
      child: Container(
        decoration: BoxDecoration(
          color: _green,
          shape: BoxShape.circle,
          border: Border.all(color: _gold, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.spa_rounded, color: _gold, size: 30),
      ),
    );
  }

  Widget _card() {
    final it = _item;
    final hasAudio = it != null && DhikrCompanion.assetFor(it) != null;
    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold, width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'إغلاق البطاقة',
                icon: const Icon(Icons.close_rounded, color: _green),
                onPressed: _collapse,
              ),
              const Expanded(
                child: Text(
                  'رفيق الذكر 🌿',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _green,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'إخفاء الفقاعة',
                icon: const Icon(Icons.visibility_off_outlined, color: _green),
                onPressed: _dismiss,
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  it?.text ?? '…',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiri(
                    fontSize: 20,
                    height: 1.8,
                    color: _green,
                  ),
                ),
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              if (hasAudio)
                TextButton.icon(
                  onPressed: _openApp,
                  icon: const Icon(Icons.headphones_rounded, size: 18),
                  label: const Text('استمع'),
                ),
              TextButton.icon(
                onPressed: () => _next(),
                icon: const Icon(Icons.autorenew_rounded, size: 18),
                label: const Text('ذكر آخر'),
              ),
              TextButton.icon(
                onPressed: _openApp,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('فتح مرتل'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
