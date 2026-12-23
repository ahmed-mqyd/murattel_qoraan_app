import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import 'package:murattel_qoraan_app/screens/assistant_screen/controller/assistant_controller.dart';

class AssistantView extends GetView<AssistantController> {
  const AssistantView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.backgroundColor,
      appBar: AppBar(
        backgroundColor: c.backgroundColor,
        elevation: 0,
        title: TextApp(
          text: 'المساعد',
          color: c.primaryColor,
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          tooltip: 'رجوع',
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          TextField(
            controller: controller.input,
            autofocus: true,
            textInputAction: TextInputAction.search,
            textDirection: TextDirection.rtl,
            style: TextStyle(color: c.textColor, fontSize: 15.sp),
            onSubmitted: controller.submit,
            decoration: InputDecoration(
              hintText: 'اكتب ما تريد… مثل: افتح سورة الكهف',
              hintTextDirection: TextDirection.rtl,
              filled: true,
              fillColor: c.cardBackgroundColor,
              prefixIcon: Obx(
                () => IconButton(
                  tooltip: 'تحدّث',
                  icon: Icon(
                    controller.isListening.value
                        ? Icons.stop_circle_outlined
                        : Icons.mic_none,
                    color: c.goldColor,
                  ),
                  onPressed: controller.toggleListening,
                ),
              ),
              suffixIcon: IconButton(
                tooltip: 'نفّذ',
                icon: Icon(Icons.search, color: c.goldColor),
                onPressed: () => controller.submit(controller.input.text),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: c.outlineColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: c.outlineColor),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Obx(() => _result(c)),
          Obx(() => _matches(c)),
          TextApp(
            text: 'جرّب:',
            color: c.goldColor,
            fontSize: 13.sp,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final s in AssistantController.suggestions)
                ActionChip(
                  backgroundColor: c.cardBackgroundColor,
                  side: BorderSide(color: c.outlineColor),
                  label: TextApp(text: s, color: c.textColor, fontSize: 12.sp),
                  onPressed: () => controller.submit(s),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _matches(ThemeColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.message.value.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: TextApp(
              text: controller.message.value,
              color: c.textColor,
              fontSize: 13.sp,
            ),
          ),
        for (final hit in controller.results)
          Card(
            color: c.cardBackgroundColor,
            child: ListTile(
              onTap: () => controller.openAyah(hit.surahId, hit.ayah),
              title: Text(
                hit.text,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  color: c.textColor,
                  fontSize: 17.sp,
                  height: 1.9,
                ),
              ),
              subtitle: TextApp(
                text:
                    '${SurahMetas.byId(hit.surahId).arabicName} — الآية ${hit.ayah}',
                color: c.goldColor,
                fontSize: 11.sp,
              ),
            ),
          ),
      ],
    );
  }

  Widget _result(ThemeColors c) {
    if (controller.notUnderstood.value) {
      return Padding(
        padding: EdgeInsets.only(bottom: 16.h),
        child: TextApp(
          text: 'لم أفهم الطلب. جرّب أحد الأمثلة أدناه.',
          color: c.textColor,
          fontSize: 14.sp,
        ),
      );
    }
    if (controller.pending.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: c.cardBackgroundColor,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: c.outlineColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final line in controller.describe(controller.pending))
            TextApp(
              text: line,
              color: c.textColor,
              fontSize: 14.sp,
              height: 1.8,
            ),
          SizedBox(height: 10.h),
          Row(
            children: [
              FilledButton(
                onPressed: controller.confirm,
                style: FilledButton.styleFrom(backgroundColor: c.goldColor),
                child: const Text('نفّذ'),
              ),
              SizedBox(width: 8.w),
              TextButton(
                onPressed: controller.pending.clear,
                child: Text('إلغاء', style: TextStyle(color: c.primaryColor)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
