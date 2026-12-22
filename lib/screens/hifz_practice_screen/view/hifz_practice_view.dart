import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/hifz_practice_controller.dart';
import 'next_ayah_quiz_view.dart';

/// بدائل الحفظ: تقدمي، الخطة اليومية، واختبار «ما الآية التالية؟».
class HifzPracticeView extends GetView<HifzPracticeController> {
  const HifzPracticeView({super.key});

  Future<void> _pickTime(BuildContext context) async {
    final m = controller.dailyMinutes.value;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (t != null) controller.setDailyTime(t.hour * 60 + t.minute);
  }

  Future<void> _showReport(BuildContext context) async {
    final nameCtrl = TextEditingController();
    await Get.dialog<void>(
      StatefulBuilder(
        builder: (ctx, setState) {
          final text = controller.teacherReport(name: nameCtrl.text);
          return AlertDialog(
            title: const Text('تقرير للمعلّم'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'اسم الطالب (اختياري)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(text, style: const TextStyle(height: 1.6)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: Get.back, child: const Text('إغلاق')),
              TextButton(
                onPressed: () => Share.share(text, subject: 'تقرير الحفظ'),
                child: const Text('إرسال'),
              ),
            ],
          );
        },
      ),
    );
    nameCtrl.dispose();
  }

  String _fmt(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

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
          text: 'تدريب الحفظ',
          color: c.primaryColor,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          Obx(
            () => controller.streak.value == 0
                ? const SizedBox.shrink()
                : Container(
                    margin: EdgeInsets.only(bottom: 14.h),
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFF064E3B),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_fire_department_outlined,
                          color: c.goldColor,
                          size: 28.r,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: TextApp(
                            text:
                                'مواظب منذ ${controller.streak.value} ${controller.streak.value == 1 ? 'يوم' : 'أيام'} — بارك الله في عزمك',
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          _card(
            c,
            child: Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextApp(
                    text: 'الورد اليومي',
                    color: c.primaryColor,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: c.goldColor,
                    value: controller.dailyEnabled.value,
                    onChanged: controller.setDaily,
                    title: TextApp(
                      text: 'تذكير يومي بمراجعة الحفظ',
                      color: c.textColor,
                      fontSize: 14.sp,
                    ),
                  ),
                  if (controller.dailyEnabled.value)
                    OutlinedButton.icon(
                      onPressed: () => _pickTime(context),
                      icon: Icon(Icons.schedule, color: c.goldColor),
                      label: TextApp(
                        text: 'الوقت: ${_fmt(controller.dailyMinutes.value)}',
                        color: c.primaryColor,
                      ),
                    ),
                  SizedBox(height: 8.h),
                  OutlinedButton.icon(
                    onPressed: () => Get.toNamed(Routes.hifzReview),
                    icon: Icon(Icons.event_repeat, color: c.goldColor),
                    label: TextApp(
                      text: 'فتح مراجعة اليوم',
                      color: c.primaryColor,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  OutlinedButton.icon(
                    onPressed: () => _showReport(context),
                    icon: Icon(Icons.assignment_outlined, color: c.goldColor),
                    label: TextApp(
                      text: 'تقرير للمعلّم',
                      color: c.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 14.h),
          _card(
            c,
            child: Obx(() {
              final choices = controller.quizSurahChoices;
              final selected = choices.contains(controller.quizSurah.value)
                  ? controller.quizSurah.value
                  : choices.first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextApp(
                    text: 'اختبار: ما الآية التالية؟',
                    color: c.primaryColor,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 4.h),
                  TextApp(
                    text:
                        'تُعرض آية، وتختار الآية التي تليها من أربع. ١٠ أسئلة.',
                    color: c.textColor.withValues(alpha: 0.65),
                    fontSize: 12.sp,
                  ),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: selected,
                    items: [
                      for (final id in choices)
                        DropdownMenuItem(
                          value: id,
                          child: TextApp(
                            text: 'سورة ${SurahMetas.byId(id).arabicName}',
                            color: c.textColor,
                            fontSize: 14.sp,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) controller.quizSurah.value = v;
                    },
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.primaryColor,
                        foregroundColor: c.backgroundColor,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                      ),
                      onPressed: () {
                        controller.startQuiz(selected);
                        Get.to(() => const NextAyahQuizView());
                      },
                      child: TextApp(
                        text: 'ابدأ الاختبار',
                        color: c.backgroundColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
          SizedBox(height: 14.h),
          _card(
            c,
            child: Obx(() {
              final list = controller.progress;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextApp(
                    text: 'تقدمي في الحفظ',
                    color: c.primaryColor,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 4.h),
                  TextApp(
                    text:
                        'الآيات المضافة لمراجعتك: ${controller.totalMemorized.value}',
                    color: c.goldColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 10.h),
                  if (list.isEmpty)
                    TextApp(
                      text: 'أضف مقاطع في «مراجعة الحفظ» ليظهر تقدمك هنا.',
                      color: c.textColor.withValues(alpha: 0.65),
                      fontSize: 12.sp,
                    ),
                  for (final p in list)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextApp(
                                  text:
                                      'سورة ${SurahMetas.byId(p.surahId).arabicName}',
                                  color: c.textColor,
                                  fontSize: 13.sp,
                                ),
                              ),
                              TextApp(
                                text: '${p.memorized}/${p.total}',
                                color: c.textColor.withValues(alpha: 0.7),
                                fontSize: 12.sp,
                              ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6.r),
                            child: LinearProgressIndicator(
                              value: p.ratio,
                              minHeight: 8.h,
                              color: p.isComplete
                                  ? c.goldColor
                                  : c.primaryColor,
                              backgroundColor: c.outlineColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _card(ThemeColors c, {required Widget child}) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: c.cardBackgroundColor,
      borderRadius: BorderRadius.circular(14.r),
      border: Border.all(color: c.outlineColor),
    ),
    child: child,
  );
}
