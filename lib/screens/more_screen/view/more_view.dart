import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/utils/app_links.dart';
import 'package:murattel_qoraan_app/screens/settings_screen/view/settings_view.dart';
import 'package:murattel_qoraan_app/screens/suluk_screen/view/suluk_view.dart';

class _Item {
  const _Item(this.icon, this.title, this.onTap);

  final IconData icon;
  final String title;
  final VoidCallback onTap;
}

/// «المزيد»: كل خدمات التطبيق مجمّعة حسب الغرض (بدل القائمة الجانبية).
class MoreView extends StatelessWidget {
  const MoreView({super.key});

  static void _page(String title, Widget child) {
    Get.to(
      () => Builder(
        builder: (context) {
          final c = ThemeColors.of(context);
          return Scaffold(
            backgroundColor: c.backgroundColor,
            appBar: AppBar(
              backgroundColor: c.backgroundColor,
              elevation: 0,
              toolbarHeight: 44,
              leading: IconButton(
                tooltip: 'رجوع',
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: c.primaryColor,
                ),
                onPressed: Get.back,
              ),
              centerTitle: true,
              title: TextApp(
                text: title,
                color: c.primaryColor,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            body: child,
          );
        },
      ),
      transition: Transition.rightToLeft,
    );
  }

  Map<String, List<_Item>> get _sections => {
    'عبادتي': [
      _Item(
        Icons.schedule,
        'مواقيت الصلاة',
        () => Get.toNamed(Routes.prayerTimes),
      ),
      _Item(Icons.explore_outlined, 'القبلة', () => Get.toNamed(Routes.qibla)),
      _Item(Icons.nightlight_round, 'رمضان', () => Get.toNamed(Routes.ramadan)),
      _Item(
        Icons.shield_moon_outlined,
        'حصن المسلم',
        () => Get.toNamed(Routes.azkarLibrary),
      ),
      _Item(Icons.fingerprint, 'المسبحة', () => Get.toNamed(Routes.tasbeeh)),
      _Item(
        Icons.spa_outlined,
        'رفيق الذكر',
        () => Get.toNamed(Routes.dhikrCompanion),
      ),
    ],
    'القرآن والحفظ': [
      _Item(
        Icons.fitness_center_outlined,
        'تدريب الحفظ',
        () => Get.toNamed(Routes.hifzPractice),
      ),
      _Item(
        Icons.event_repeat,
        'مراجعة الحفظ',
        () => Get.toNamed(Routes.hifzReview),
      ),
      _Item(
        Icons.compare_arrows_rounded,
        'المتشابهات',
        () => Get.toNamed(Routes.mutashabihat),
      ),
      _Item(
        Icons.auto_stories_outlined,
        'تلاوة الصفحات',
        () => Get.toNamed(Routes.pageRecitation),
      ),
      _Item(
        Icons.school_outlined,
        'أحكام التجويد',
        () => Get.toNamed(Routes.tajweed),
      ),
      _Item(
        Icons.lightbulb_outline,
        'طرق الحفظ',
        () => Get.toNamed(Routes.learnMethods),
      ),
    ],
    'تقدّمي وإعداداتي': [
      _Item(
        Icons.insights_rounded,
        'السلوك',
        () => _page('السلوك', const SulukView()),
      ),
      _Item(
        Icons.settings_rounded,
        'الإعدادات',
        () => _page('الإعدادات', const SettingsView()),
      ),
      _Item(
        Icons.cloud_upload_outlined,
        'النسخ الاحتياطي',
        () => Get.toNamed(Routes.backup),
      ),
    ],
    'عن التطبيق': [
      _Item(
        Icons.assignment_outlined,
        'الوصية',
        () => Get.toNamed(Routes.wasiya),
      ),
      _Item(
        Icons.volunteer_activism,
        'دعم غزة',
        () => Get.toNamed(Routes.gazaAid),
      ),
      _Item(
        Icons.favorite_border,
        'ادعم التطبيق',
        () => Get.toNamed(Routes.support),
      ),
      _Item(Icons.share_rounded, 'شارك التطبيق', shareApp),
      _Item(Icons.star_rounded, 'قيّم التطبيق', rateApp),
      _Item(Icons.chat_outlined, 'تواصل معنا', contactDeveloper),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.backgroundColor,
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        children: [
          TextApp(
            text: 'المزيد',
            color: c.primaryColor,
            fontSize: 22.sp,
            fontWeight: FontWeight.bold,
          ),
          for (final section in _sections.entries) ...[
            SizedBox(height: 18.h),
            TextApp(
              text: section.key,
              color: c.goldColor,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: 8.h),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 10.h,
              crossAxisSpacing: 10.w,
              childAspectRatio: 1.0,
              children: [for (final item in section.value) _tile(c, item)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(ThemeColors c, _Item item) {
    return Material(
      color: c.cardBackgroundColor,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: () {
          HapticFeedback.selectionClick();
          item.onTap();
        },
        child: Container(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: c.outlineColor),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: c.goldColor, size: 28.r),
              SizedBox(height: 8.h),
              TextApp(
                text: item.title,
                color: c.textColor,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
