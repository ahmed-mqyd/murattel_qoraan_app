import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/hifz_practice_controller.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

class NextAyahQuizView extends GetView<HifzPracticeController> {
  const NextAyahQuizView({super.key});

  Widget _ayahText(String text, Color color, double size) => Directionality(
    textDirection: TextDirection.rtl,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.amiri(
        textStyle: TextStyle(fontSize: size, color: color, height: 1.9),
      ),
    ),
  );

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
          text: 'ما الآية التالية؟',
          color: c.primaryColor,
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const AppLoading();
        }
        if (controller.loadFailed.value || controller.tooShort.value) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: TextApp(
                text: controller.tooShort.value
                    ? 'هذه السورة قصيرة جداً لهذا الاختبار. اختر سورة أطول.'
                    : 'تعذّر تحميل السورة. تحقق من الاتصال وحاول مجدداً.',
                color: c.textColor.withValues(alpha: 0.8),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (controller.finished) {
          final total = controller.questions.length;
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    color: c.goldColor,
                    size: 56.r,
                  ),
                  SizedBox(height: 12.h),
                  TextApp(
                    text: 'نتيجتك: ${controller.score.value} من $total',
                    color: c.primaryColor,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.primaryColor,
                      foregroundColor: c.backgroundColor,
                    ),
                    onPressed: () =>
                        controller.startQuiz(controller.quizSurah.value),
                    child: TextApp(
                      text: 'اختبار جديد',
                      color: c.backgroundColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final q = controller.questions[controller.current.value];
        final answered = controller.answered.value;
        return ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            TextApp(
              text:
                  'السؤال ${controller.current.value + 1} من ${controller.questions.length}',
              color: c.textColor.withValues(alpha: 0.65),
              fontSize: 12.sp,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: c.goldColor.withValues(alpha: 0.5)),
              ),
              child: _ayahText(q.promptAyah, c.textColor, 22.sp),
            ),
            SizedBox(height: 16.h),
            TextApp(
              text: 'اختر الآية التي تليها:',
              color: c.primaryColor,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: 8.h),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: Material(
                  color: answered == -1
                      ? c.cardBackgroundColor
                      : i == q.correctIndex
                      ? const Color(0xFF2E7D32).withValues(alpha: 0.25)
                      : i == answered
                      ? const Color(0xFFB3261E).withValues(alpha: 0.25)
                      : c.cardBackgroundColor,
                  borderRadius: BorderRadius.circular(12.r),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12.r),
                    onTap: () => controller.answer(i),
                    child: Padding(
                      padding: EdgeInsets.all(12.w),
                      child: _ayahText(q.options[i], c.textColor, 18.sp),
                    ),
                  ),
                ),
              ),
            if (answered != -1)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.primaryColor,
                  foregroundColor: c.backgroundColor,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
                onPressed: controller.next,
                child: TextApp(
                  text: 'التالي',
                  color: c.backgroundColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        );
      }),
    );
  }
}
