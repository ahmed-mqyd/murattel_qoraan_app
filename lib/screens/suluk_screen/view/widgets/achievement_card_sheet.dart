import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/utils/app_links.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../controller/suluk_controller.dart';

/// بطاقة إنجاز قابلة للمشاركة كصورة عن وسام مكتسب. لا تحمل أي بيانات شخصية.
class AchievementCardSheet extends StatefulWidget {
  const AchievementCardSheet({super.key, required this.badge});

  final AchievementBadge badge;

  static Future<void> show(AchievementBadge badge) {
    return Get.bottomSheet(
      AchievementCardSheet(badge: badge),
      isScrollControlled: true,
    );
  }

  @override
  State<AchievementCardSheet> createState() => _AchievementCardSheetState();
}

class _AchievementCardSheetState extends State<AchievementCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/achievement_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(data.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text:
            'نلتُ وسام «${widget.badge.title}» في مرتل القرآن 🤍\n$playStoreUrl',
      );
    } catch (e) {
      debugPrint('Achievement card share failed: $e');
      Get.snackbar('مرتل القرآن', 'تعذّرت مشاركة البطاقة، حاول مجدداً.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final b = widget.badge;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: c.cardBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: _cardKey,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: 28.h,
                    horizontal: 20.w,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF003527), Color(0xFF064E3B)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: const Color(0xFFC5A059),
                      width: 1.5.w,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(b.emoji, style: TextStyle(fontSize: 64.sp)),
                      SizedBox(height: 12.h),
                      Text(
                        'وسام جديد',
                        style: GoogleFonts.amiri(
                          textStyle: TextStyle(
                            fontSize: 16.sp,
                            color: const Color(0xFFC5A059),
                          ),
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        b.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          textStyle: TextStyle(
                            fontSize: 28.sp,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        b.subtitle,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          textStyle: TextStyle(
                            fontSize: 16.sp,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                      SizedBox(height: 18.h),
                      Text(
                        'مُرَتِّل القرآن',
                        style: GoogleFonts.amiri(
                          textStyle: TextStyle(
                            fontSize: 14.sp,
                            color: const Color(0xFFC5A059),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.primaryColor,
                    foregroundColor: c.backgroundColor,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  onPressed: _sharing ? null : _share,
                  icon: _sharing
                      ? SizedBox(
                          width: 16.r,
                          height: 16.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.backgroundColor,
                          ),
                        )
                      : const Icon(Icons.share_rounded),
                  label: TextApp(
                    text: 'شارك إنجازك',
                    color: c.backgroundColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(Routes.support);
                },
                child: TextApp(
                  text: 'أفادك التطبيق؟ تعرّف على طرق دعمه',
                  color: c.goldColor,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
