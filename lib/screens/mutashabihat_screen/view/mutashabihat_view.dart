import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/services/mutashabihat_quiz.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/mutashabihat_controller.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

/// مدرّب المتشابهات: بداية آية مشتركة بين موضعين، ومطلوب التكملة الصحيحة
/// في السورة المذكورة. التمرين يخصّ الفرق بين المواضع، لا الحفظ من الصفر.
class MutashabihatView extends GetView<MutashabihatController> {
  const MutashabihatView({super.key});

  static String _ar(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  Widget _text(String text, Color color, double size) => Directionality(
    textDirection: TextDirection.rtl,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.amiri(
        textStyle: TextStyle(fontSize: size, color: color, height: 1.9),
      ),
    ),
  );

  Widget _reveal(ThemeColors c, QuizAyah a) => Container(
    width: double.infinity,
    margin: EdgeInsets.only(bottom: 8.h),
    padding: EdgeInsets.all(12.w),
    decoration: BoxDecoration(
      color: c.cardBackgroundColor,
      borderRadius: BorderRadius.circular(12.r),
      border: Border.all(color: c.outlineColor),
    ),
    child: Column(
      children: [
        _text(a.text.replaceAll('\uFEFF', ''), c.textColor, 17.sp),
        TextApp(
          text: 'سورة ${a.surahName} — الآية ${_ar(a.ayah)}',
          color: c.goldColor,
          fontSize: 12.sp,
          fontWeight: FontWeight.bold,
        ),
      ],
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
          text: 'مدرّب المتشابهات',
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
        if (controller.failed.value) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextApp(
                    text: 'تعذّر تحميل الأسئلة.',
                    color: c.textColor.withValues(alpha: 0.8),
                  ),
                  TextButton(
                    onPressed: controller.start,
                    child: TextApp(text: 'إعادة المحاولة', color: c.goldColor),
                  ),
                ],
              ),
            ),
          );
        }
        if (controller.finished) {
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
                    text:
                        'نتيجتك: ${controller.score.value} من ${controller.questions.length}',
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
                    onPressed: controller.start,
                    child: TextApp(
                      text: 'أسئلة جديدة',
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
                  'السؤال ${_ar(controller.current.value + 1)} من ${_ar(controller.questions.length)}',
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
              child: Column(
                children: [
                  TextApp(
                    text: 'في سورة ${q.target.surahName}',
                    color: c.goldColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  _text('${q.prefix} …', c.textColor, 24.sp),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            TextApp(
              text: 'ما تكملة الآية في هذه السورة؟',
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
                      child: _text(q.options[i], c.textColor, 19.sp),
                    ),
                  ),
                ),
              ),
            if (answered != -1) ...[
              SizedBox(height: 4.h),
              TextApp(
                text: 'قارن بين الموضعين:',
                color: c.primaryColor,
                fontSize: 13.sp,
                fontWeight: FontWeight.bold,
              ),
              SizedBox(height: 6.h),
              _reveal(c, q.target),
              _reveal(c, q.twin),
              SizedBox(height: 4.h),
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
          ],
        );
      }),
    );
  }
}
