import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/theme/app_theme.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/page_recitation_controller.dart';
import 'package:murattel_qoraan_app/core/widgets/app_card.dart';

/// اختر صفحة أو عدة صفحات من مصحفك الورقي ليتلوها القارئ المختار في التطبيق.
class PageRecitationView extends GetView<PageRecitationController> {
  const PageRecitationView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final audio = Get.find<AudioController>();
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: TextApp(
          text: 'تلاوة صفحات المصحف',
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
          TextApp(
            text:
                'افتح مصحفك على الصفحة التي تريد، واكتب رقمها هنا، ثم استمع إليها '
                'بصوت القارئ المختار في الإعدادات وتابع بعينك.',
            color: c.textColor.withValues(alpha: 0.75),
            fontSize: 13.sp,
          ),
          SizedBox(height: 12.h),
          Obx(
            () => FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainerLight,
                foregroundColor: Colors.white,
              ),
              onPressed: controller.scanning.value ? null : _scan,
              icon: controller.scanning.value
                  ? SizedBox.square(
                      dimension: 18.r,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_camera_outlined),
              label: Text(
                controller.scanning.value
                    ? 'جاري التعرّف...'
                    : 'صوّر الصفحة للتعرّف عليها',
              ),
            ),
          ),
          SizedBox(height: 6.h),
          TextApp(
            text:
                'اجعل الصفحة كاملة ومستوية في إضاءة جيدة. التعرّف على جهازك ولا '
                'تُرسل الصورة.',
            color: c.textColor.withValues(alpha: 0.55),
            fontSize: 11.sp,
          ),
          SizedBox(height: 16.h),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: _PageStepper(
                    label: 'من صفحة',
                    value: controller.fromPage.value,
                    onChanged: controller.setFrom,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _PageStepper(
                    label: 'إلى صفحة',
                    value: controller.toPage.value,
                    onChanged: controller.setTo,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Obx(
            () => Wrap(
              spacing: 8.w,
              children: [
                for (final s in const [0.75, 1.0, 1.25])
                  ChoiceChip(
                    label: Text('${s}x'),
                    selected: controller.speed.value == s,
                    onSelected: (_) => controller.setSpeed(s),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Obx(
            () => Row(
              children: [
                TextApp(
                  text: 'الفاصل بين الآيات: ${controller.gapSeconds.value} ث',
                  color: c.textColor,
                  fontSize: 12.sp,
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 5,
                    divisions: 5,
                    value: controller.gapSeconds.value.toDouble(),
                    onChanged: (v) => controller.gapSeconds.value = v.round(),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Obx(() {
            // يعتمد الزر على حالة المشغّل فنقرأها داخل Obx
            final playing =
                audio.isPlaying.value &&
                audio.playingSelectionKey.value == 'page_recitation';
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 32.r,
                  onPressed: controller.seekPrevious,
                  icon: Icon(
                    Icons.skip_previous_rounded,
                    color: c.primaryColor,
                  ),
                ),
                controller.isLoading.value
                    ? SizedBox(
                        width: 48.r,
                        height: 48.r,
                        child: CircularProgressIndicator(color: c.goldColor),
                      )
                    : IconButton(
                        iconSize: 56.r,
                        onPressed: controller.togglePlayPause,
                        icon: Icon(
                          playing
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          color: c.goldColor,
                        ),
                      ),
                IconButton(
                  iconSize: 32.r,
                  onPressed: controller.seekNext,
                  icon: Icon(Icons.skip_next_rounded, color: c.primaryColor),
                ),
              ],
            );
          }),
          Obx(
            () => controller.failed.value
                ? Padding(
                    padding: EdgeInsets.only(top: 8.h),
                    child: TextApp(
                      text: 'تعذّر التشغيل. تحقق من الاتصال وحاول مجدداً.',
                      color: Colors.redAccent,
                      fontSize: 12.sp,
                      textAlign: TextAlign.center,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Future<void> _scan() async {
    try {
      final found = await controller.scanPage();
      if (found == null) return;
      // لا يُعتمد التعرّف دون تأكيد المستخدم
      final choice = await Get.dialog<String>(
        AlertDialog(
          title: Text('صفحة ${found.page}'),
          content: Text('تبدأ في ${found.surah}. هل هي صفحتك؟'),
          actions: [
            TextButton(onPressed: Get.back, child: const Text('لا')),
            TextButton(
              onPressed: () => Get.back(result: 'listen'),
              child: const Text('استمع إليها'),
            ),
            TextButton(
              onPressed: () => Get.back(result: 'open'),
              child: const Text('افتح المصحف'),
            ),
          ],
        ),
      );
      if (choice == null) return;
      controller.setFrom(found.page);
      controller.setTo(found.page);
      if (choice == 'listen') {
        await controller.play();
      } else {
        await Get.toNamed(Routes.mushafReader, arguments: found.page);
      }
    } on FormatException {
      Get.snackbar(
        'مرتل القرآن',
        'لم أتعرّف على الصفحة. أعد التصوير بإضاءة أفضل أو اكتب رقمها.',
      );
    } catch (e) {
      debugPrint('PageRecitation: فشل التصوير: $e');
      Get.snackbar(
        'مرتل القرآن',
        'تعذر التصوير. تأكد من إذن الكاميرا أو اكتب رقم الصفحة.',
      );
    }
  }
}

class _PageStepper extends StatelessWidget {
  const _PageStepper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return AppCard(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Column(
        children: [
          TextApp(
            text: label,
            color: c.textColor.withValues(alpha: 0.7),
            fontSize: 12.sp,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: value > 1 ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              InkWell(
                onTap: () async {
                  final ctrl = TextEditingController(text: '$value');
                  final result = await Get.dialog<int>(
                    AlertDialog(
                      title: Text(label),
                      content: TextField(
                        controller: ctrl,
                        keyboardType: TextInputType.number,
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: '١ – $kMushafPageCount',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Get.back(result: int.tryParse(ctrl.text)),
                          child: const Text('تم'),
                        ),
                      ],
                    ),
                  );
                  if (result != null) onChanged(result);
                },
                child: TextApp(
                  text: '$value',
                  color: c.primaryColor,
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: value < kMushafPageCount
                    ? () => onChanged(value + 1)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
