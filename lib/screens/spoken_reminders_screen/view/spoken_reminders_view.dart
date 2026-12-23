import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/data/spoken_reminders_data.dart';
import 'package:murattel_qoraan_app/core/services/dhikr_bubble_service.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/spoken_reminders_controller.dart';

/// إعدادات التذكيرات الناطقة: مفتاح لكل نوع وساعات الهدوء.
class SpokenRemindersView extends GetView<SpokenRemindersController> {
  const SpokenRemindersView({super.key});

  Future<void> _pickTime(
    BuildContext context,
    int current,
    void Function(int) onPicked,
  ) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (t != null) onPicked(t.hour * 60 + t.minute);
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
          text: 'إعدادات رفيق الذكر',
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
                'اختر الأذكار التي تريد أن تُذكَّر بها. تُرسَل في أوقات متفرقة نهاراً، '
                'وتتجنب أوقات الأذان وساعات الهدوء.',
            color: c.textColor.withValues(alpha: 0.7),
            fontSize: 13.sp,
          ),
          SizedBox(height: 16.h),
          for (final t in kSpokenTypes)
            Container(
              margin: EdgeInsets.only(bottom: 10.h),
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: c.outlineColor),
              ),
              child: Obx(
                () => SwitchListTile(
                  activeThumbColor: c.goldColor,
                  value: controller.enabled[t.key] ?? false,
                  onChanged: (v) => controller.toggle(t.key, v),
                  title: TextApp(
                    text: t.title,
                    color: c.textColor,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  subtitle: TextApp(
                    text: t.subtitle,
                    color: c.textColor.withValues(alpha: 0.65),
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ),
          if (DhikrBubbleService.isSupported) ...[
            SizedBox(height: 4.h),
            Container(
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: c.outlineColor),
              ),
              child: Obx(
                () => Column(
                  children: [
                    SwitchListTile(
                      activeThumbColor: c.goldColor,
                      value: controller.bubbleEnabled.value,
                      onChanged: controller.toggleBubble,
                      title: TextApp(
                        text: 'الفقاعة العائمة',
                        color: c.textColor,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      subtitle: TextApp(
                        text:
                            'فقاعة صغيرة فوق التطبيقات؛ اضغطها لذكر قصير. '
                            'تحتاج إذن «الظهور فوق التطبيقات».',
                        color: c.textColor.withValues(alpha: 0.65),
                        fontSize: 12.sp,
                      ),
                    ),
                    if (controller.bubbleDenied.value)
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
                        child: TextApp(
                          text:
                              'لم يُمنح الإذن، فلم تُفعَّل الفقاعة. يمكنك منحه من إعدادات الهاتف ثم المحاولة.',
                          color: const Color(0xFFBA1A1A),
                          fontSize: 12.sp,
                        ),
                      ),
                    if (controller.bubbleEnabled.value)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: true, label: Text('يمين')),
                            ButtonSegment(value: false, label: Text('يسار')),
                          ],
                          selected: {controller.bubbleRight.value},
                          onSelectionChanged: (s) =>
                              controller.setBubbleSide(right: s.first),
                        ),
                      ),
                    SizedBox(height: 10.h),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(height: 12.h),
          TextApp(
            text: 'عدد التذكيرات في اليوم',
            color: c.primaryColor,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 8.h),
          Obx(
            () => Wrap(
              spacing: 8.w,
              children: [
                for (final (value, label) in const [
                  (0, 'بلا حد'),
                  (2, '٢'),
                  (4, '٤'),
                  (6, '٦'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: controller.maxPerDay.value == value,
                    onSelected: (_) => controller.setMaxPerDay(value),
                  ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          TextApp(
            text: 'ساعات الهدوء',
            color: c.primaryColor,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 8.h),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(
                      context,
                      controller.quietStart.value,
                      (m) => controller.setQuiet(start: m),
                    ),
                    child: TextApp(
                      text:
                          'من ${SpokenRemindersController.formatMinutes(controller.quietStart.value)}',
                      color: c.primaryColor,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(
                      context,
                      controller.quietEnd.value,
                      (m) => controller.setQuiet(end: m),
                    ),
                    child: TextApp(
                      text:
                          'إلى ${SpokenRemindersController.formatMinutes(controller.quietEnd.value)}',
                      color: c.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          TextApp(
            text:
                'ملاحظة: الأصوات المسجّلة بصوت بشري قيد الإعداد؛ حتى تصل تعمل التذكيرات بصوت الإشعار المعتاد.',
            color: c.textColor.withValues(alpha: 0.55),
            fontSize: 11.sp,
          ),
        ],
      ),
    );
  }
}
