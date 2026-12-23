import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/screens/home_screen/controller/home_controller.dart';

/// «اليوم»: الصلاة القادمة، والمراجعة المستحقة، واختصاراتي.
class HomeTodaySection extends GetView<HomeController> {
  const HomeTodaySection({super.key});

  static const _labels = <String, (IconData, String)>{
    Routes.prayerTimes: (Icons.schedule, 'المواقيت'),
    Routes.qibla: (Icons.explore_outlined, 'القبلة'),
    Routes.dhikrCompanion: (Icons.spa_outlined, 'رفيق الذكر'),
    Routes.tasbeeh: (Icons.fingerprint, 'المسبحة'),
    Routes.hifzReview: (Icons.replay, 'المراجعة'),
    Routes.hifzPractice: (Icons.school_outlined, 'تدريب الحفظ'),
    Routes.azkarLibrary: (Icons.menu_book_outlined, 'حصن المسلم'),
    Routes.pageRecitation: (Icons.auto_stories_outlined, 'الصفحات'),
    Routes.tajweed: (Icons.record_voice_over_outlined, 'التجويد'),
    Routes.downloads: (Icons.download_outlined, 'التنزيلات'),
  };

  Future<void> _open(String route) async {
    HapticFeedback.selectionClick();
    await Get.toNamed(route);
    controller.loadToday();
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Obx(() {
      final prayer = controller.nextPrayer.value;
      final due = controller.dueReviews.value;
      return Column(
        children: [
          if (prayer != null)
            _row(
              c,
              Icons.mosque_outlined,
              'الصلاة القادمة: ${prayer.name} '
              '${DateFormat.Hm().format(prayer.time)}',
              Routes.prayerTimes,
            ),
          if (due > 0)
            _row(
              c,
              Icons.replay,
              'لديك $due من مقاطع المراجعة اليوم',
              Routes.hifzReview,
            ),
          Row(
            children: [
              for (final route in controller.shortcuts)
                Expanded(child: _shortcut(c, route)),
            ],
          ),
        ],
      );
    });
  }

  Widget _row(ThemeColors c, IconData icon, String text, String route) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: _card(
        c,
        onTap: () => _open(route),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Row(
          children: [
            Icon(icon, color: c.goldColor, size: 22.r),
            SizedBox(width: 10.w),
            Expanded(
              child: TextApp(
                text: text,
                color: c.textColor,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shortcut(ThemeColors c, String route) {
    final (icon, label) = _labels[route]!;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: _card(
        c,
        onTap: () => _open(route),
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Column(
          children: [
            Icon(icon, color: c.goldColor, size: 24.r),
            SizedBox(height: 6.h),
            TextApp(
              text: label,
              color: c.textColor,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    ThemeColors c, {
    required VoidCallback onTap,
    required EdgeInsets padding,
    required Widget child,
  }) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: c.cardBackgroundColor,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: c.outlineColor),
          ),
          child: child,
        ),
      ),
    );
  }
}
