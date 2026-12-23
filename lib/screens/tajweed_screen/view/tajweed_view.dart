import 'package:murattel_qoraan_app/core/services/explanation_speech.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/data/tajweed_data.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/core/widgets/app_card.dart';

/// قائمة دروس التجويد.
class TajweedView extends StatelessWidget {
  const TajweedView({super.key});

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
          text: 'أحكام التجويد',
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
          for (final lesson in kTajweedLessons)
            AppCard(
              margin: EdgeInsets.only(bottom: 12.h),
              child: ListTile(
                onTap: () => Get.to(() => _LessonView(lesson: lesson)),
                title: TextApp(
                  text: lesson.title,
                  color: c.textColor,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                ),
                subtitle: Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: TextApp(
                    text: lesson.summary,
                    color: c.textColor.withValues(alpha: 0.65),
                    fontSize: 12.sp,
                  ),
                ),
                trailing: Icon(Icons.chevron_left, color: c.goldColor),
              ),
            ),
          SizedBox(height: 8.h),
          TextApp(
            text:
                'الدروس برواية حفص عن عاصم، وهي ملخصات مبسّطة للتعلّم الأولي. '
                'للإتقان تتلمذ على مقرئ متقن.',
            color: c.textColor.withValues(alpha: 0.55),
            fontSize: 11.sp,
          ),
        ],
      ),
    );
  }
}

class _LessonView extends StatelessWidget {
  const _LessonView({required this.lesson});
  final TajweedLesson lesson;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return PopScope(
      onPopInvokedWithResult: (_, _) => ExplanationSpeech.stop(),
      child: Scaffold(
        backgroundColor: c.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: TextApp(
            text: lesson.title,
            color: c.primaryColor,
            fontSize: 17.sp,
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
            for (final rule in lesson.rules)
              AppCard(
                margin: EdgeInsets.only(bottom: 14.h),
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextApp(
                            text: rule.name,
                            color: c.goldColor,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Obx(
                          () => IconButton(
                            tooltip: 'استمع للشرح',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              ExplanationSpeech.speaking.value == rule.name
                                  ? Icons.stop_circle
                                  : Icons.volume_up_rounded,
                              color: c.primaryColor,
                            ),
                            onPressed: () => ExplanationSpeech.toggle(
                              rule.name,
                              '${rule.name}. ${rule.definition}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    TextApp(
                      text: rule.definition,
                      color: c.textColor,
                      fontSize: 13.sp,
                    ),
                    if (rule.letters != null) ...[
                      SizedBox(height: 8.h),
                      TextApp(
                        text: 'الحروف: ${rule.letters}',
                        color: c.primaryColor,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                    for (final ex in rule.examples) ...[
                      SizedBox(height: 10.h),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          '﴿${ex.text}﴾',
                          style: GoogleFonts.amiri(
                            textStyle: TextStyle(
                              fontSize: 22.sp,
                              color: c.textColor,
                            ),
                          ),
                        ),
                      ),
                      TextApp(
                        text: ex.note == null
                            ? ex.ref
                            : '${ex.ref} — ${ex.note}',
                        color: c.textColor.withValues(alpha: 0.6),
                        fontSize: 11.sp,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
