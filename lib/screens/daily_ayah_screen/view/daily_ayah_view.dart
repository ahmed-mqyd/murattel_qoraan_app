import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/utils/app_links.dart';
import 'package:share_plus/share_plus.dart';

import '../controller/daily_ayah_controller.dart';

/// آية اليوم مع تفسيرها الميسّر، ومشاركة وفتح السورة.
class DailyAyahView extends GetView<DailyAyahController> {
  const DailyAyahView({super.key});

  String _ar(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: TextApp(
          text: 'آية اليوم',
          color: c.primaryColor,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator(color: c.goldColor));
        }
        final a = controller.ayah.value;
        if (controller.failed.value || a == null) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextApp(
                    text: 'تعذّر تحميل آية اليوم. تحقق من الاتصال.',
                    color: c.textColor.withValues(alpha: 0.8),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12.h),
                  TextButton(
                    onPressed: controller.load,
                    child: TextApp(text: 'إعادة المحاولة', color: c.goldColor),
                  ),
                ],
              ),
            ),
          );
        }

        final ref = 'سورة ${a.surahName} — الآية ${_ar(a.ref.ayah)}';
        return ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            Container(
              padding: EdgeInsets.symmetric(vertical: 28.h, horizontal: 18.w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF003527), Color(0xFF064E3B)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: const Color(0xFFC5A059)),
              ),
              child: Column(
                children: [
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      '﴿${a.text}﴾',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        textStyle: TextStyle(
                          fontSize: 26.sp,
                          color: Colors.white,
                          height: 2.0,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextApp(
                    text: ref,
                    color: c.goldColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            if (a.tafsir != null)
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: c.cardBackgroundColor,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: c.outlineColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextApp(
                      text: 'التفسير الميسّر',
                      color: c.primaryColor,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                    SizedBox(height: 8.h),
                    TextApp(
                      text: a.tafsir!,
                      color: c.textColor,
                      fontSize: 14.sp,
                    ),
                  ],
                ),
              ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.primaryColor,
                      foregroundColor: c.backgroundColor,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    onPressed: () => Share.share(
                      '﴿${a.text}﴾\n[$ref]\n\n'
                      '${a.tafsir == null ? '' : 'التفسير الميسّر: ${a.tafsir}\n\n'}'
                      'من تطبيق مرتل القرآن\n$playStoreUrl',
                    ),
                    icon: const Icon(Icons.share_rounded),
                    label: TextApp(
                      text: 'شارك',
                      color: c.backgroundColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    onPressed: () => Get.toNamed(
                      Routes.mushafReader,
                      arguments: {
                        'id': a.ref.surahId,
                        'name': a.surahName,
                        'initialAyahIndex': a.ref.ayah - 1,
                      },
                    ),
                    icon: Icon(Icons.menu_book_rounded, color: c.goldColor),
                    label: TextApp(text: 'افتح السورة', color: c.primaryColor),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: c.outlineColor),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: c.goldColor,
                    value: controller.notifyEnabled.value,
                    onChanged: controller.setNotify,
                    title: TextApp(
                      text: 'إشعار يومي بآية اليوم',
                      color: c.textColor,
                      fontSize: 14.sp,
                    ),
                  ),
                  if (controller.notifyEnabled.value)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final m = controller.notifyMinutes.value;
                        final t = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
                        );
                        if (t != null) {
                          controller.setNotifyTime(t.hour * 60 + t.minute);
                        }
                      },
                      icon: Icon(Icons.schedule, color: c.goldColor),
                      label: TextApp(
                        text:
                            'الوقت: ${(controller.notifyMinutes.value ~/ 60).toString().padLeft(2, '0')}:${(controller.notifyMinutes.value % 60).toString().padLeft(2, '0')}',
                        color: c.primaryColor,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            TextApp(
              text:
                  'تتجدد الآية كل يوم. تدبّرها، واختر منها عملاً واحداً اليوم.',
              color: c.textColor.withValues(alpha: 0.6),
              fontSize: 12.sp,
              textAlign: TextAlign.center,
            ),
          ],
        );
      }),
    );
  }
}
