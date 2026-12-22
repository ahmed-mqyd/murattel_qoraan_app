import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/word_practice_controller.dart';

/// ورقة تدريب على نطق كلمات آية وتكرارها.
class WordPracticeSheet extends StatelessWidget {
  const WordPracticeSheet({
    super.key,
    required this.surahId,
    required this.ayah,
  });

  final int surahId;
  final int ayah;

  static Future<void> show(
    int surahId,
    int ayah, {
    String? focusWord,
    int? positionHint,
  }) {
    final tag = 'word_$surahId:$ayah';
    Get.put(
      WordPracticeController(
        surahId: surahId,
        ayah: ayah,
        focusWord: focusWord,
        positionHint: positionHint,
      ),
      tag: tag,
    );
    return Get.bottomSheet(
      WordPracticeSheet(surahId: surahId, ayah: ayah),
      isScrollControlled: true,
    ).whenComplete(() => Get.delete<WordPracticeController>(tag: tag));
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final controller = Get.find<WordPracticeController>(
      tag: 'word_$surahId:$ayah',
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: c.cardBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return SizedBox(
                height: 160.h,
                child: Center(
                  child: CircularProgressIndicator(color: c.goldColor),
                ),
              );
            }
            if (controller.failed.value) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextApp(
                    text: 'تعذّر تحميل كلمات الآية. تحقق من الاتصال.',
                    color: c.textColor,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12.h),
                  TextButton(
                    onPressed: controller.retry,
                    child: TextApp(text: 'إعادة المحاولة', color: c.goldColor),
                  ),
                ],
              );
            }
            final w = controller.current!;
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextApp(
                    text: 'نطق كلمات الآية $ayah',
                    color: c.primaryColor,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 4.h),
                  TextApp(
                    text: 'اختر كلمة لتسمع نطقها وتكرّرها.',
                    color: c.textColor.withValues(alpha: 0.65),
                    fontSize: 12.sp,
                  ),
                  SizedBox(height: 12.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (var i = 0; i < controller.words.length; i++)
                        ChoiceChip(
                          label: Text(
                            controller.words[i].text,
                            style: GoogleFonts.amiri(
                              textStyle: TextStyle(
                                fontSize: 20.sp,
                                color: controller.selected.value == i
                                    ? c.backgroundColor
                                    : c.textColor,
                              ),
                            ),
                          ),
                          selected: controller.selected.value == i,
                          selectedColor: c.primaryColor,
                          backgroundColor: c.backgroundColor,
                          onSelected: (_) => controller.select(i),
                        ),
                    ],
                  ),
                  if (w.transliteration.isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        TextApp(
                          text: 'النطق بالحروف اللاتينية: ',
                          color: c.textColor.withValues(alpha: 0.65),
                          fontSize: 12.sp,
                        ),
                        Text(
                          w.transliteration,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: c.goldColor,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 12.h),
                  _row(
                    'عدد التكرار',
                    controller.repeat.value,
                    1,
                    20,
                    controller.setRepeat,
                    c,
                    'مرة',
                  ),
                  _row(
                    'الفاصل',
                    controller.gapSeconds.value,
                    0,
                    5,
                    controller.setGap,
                    c,
                    'ث',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextApp(
                          text: 'السرعة',
                          color: c.textColor,
                          fontSize: 14.sp,
                        ),
                      ),
                      Wrap(
                        spacing: 6.w,
                        children: [
                          for (final v in WordPracticeController.speeds)
                            ChoiceChip(
                              label: TextApp(
                                text: '${v}x',
                                fontSize: 12.sp,
                                color: controller.speed.value == v
                                    ? c.backgroundColor
                                    : c.textColor,
                              ),
                              selected: controller.speed.value == v,
                              selectedColor: c.primaryColor,
                              backgroundColor: c.backgroundColor,
                              onSelected: (_) => controller.setSpeed(v),
                            ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: c.primaryColor,
                            foregroundColor: c.backgroundColor,
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                          ),
                          onPressed: controller.play,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: TextApp(
                            text: 'تشغيل وتكرار',
                            color: c.backgroundColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      OutlinedButton.icon(
                        onPressed: controller.stop,
                        icon: Icon(Icons.stop_rounded, color: c.primaryColor),
                        label: TextApp(text: 'إيقاف', color: c.primaryColor),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _row(
    String label,
    int value,
    int min,
    int max,
    void Function(int) onChanged,
    ThemeColors c,
    String suffix,
  ) {
    return Row(
      children: [
        Expanded(
          child: TextApp(text: label, color: c.textColor, fontSize: 14.sp),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.remove_circle_outline, color: c.primaryColor),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 52.w,
          child: Center(
            child: TextApp(
              text: '$value $suffix',
              color: c.goldColor,
              fontSize: 13.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.add_circle_outline, color: c.primaryColor),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
