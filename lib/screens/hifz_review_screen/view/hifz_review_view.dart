import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/models/hifz_review_item.dart';
import 'package:murattel_qoraan_app/core/models/surah_meta.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/hifz_review_controller.dart';
import 'hifz_review_session_view.dart';

/// قائمة مقاطع مراجعة الحفظ: المستحق اليوم، وكل المقاطع، وإضافة مقطع.
class HifzReviewView extends GetView<HifzReviewController> {
  const HifzReviewView({super.key});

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
          text: 'مراجعة الحفظ',
          color: c.primaryColor,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.primaryColor,
        foregroundColor: c.backgroundColor,
        onPressed: () => _showAddSheet(context, c),
        icon: const Icon(Icons.add),
        label: TextApp(
          text: 'إضافة مقطع',
          color: c.backgroundColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: Obx(() {
        final due = controller.dueItems;
        final all = controller.items.toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        if (all.isEmpty) return _emptyState(c);

        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 100.h),
          children: [
            _summaryCard(c, due.length, all.length),
            SizedBox(height: 20.h),
            if (due.isNotEmpty) ...[
              _sectionTitle('مستحق اليوم', c),
              for (final item in due) _itemCard(item, c, isDue: true),
              SizedBox(height: 12.h),
            ],
            _sectionTitle('كل المقاطع', c),
            for (final item in all) _itemCard(item, c, isDue: false),
          ],
        );
      }),
    );
  }

  Widget _emptyState(ThemeColors c) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_edu_outlined, color: c.goldColor, size: 56.r),
            SizedBox(height: 16.h),
            TextApp(
              text: 'ابدأ بإضافة مقطع حفظته',
              color: c.primaryColor,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: 8.h),
            TextApp(
              text:
                  'يجدول التطبيق مراجعته على فترات متباعدة بحسب تقييمك لنفسك، فيثبت الحفظ بأقل جهد.',
              color: c.textColor.withValues(alpha: 0.7),
              fontSize: 13.sp,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(ThemeColors c, int due, int total) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: const Color(0xFF064E3B),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Icon(Icons.event_repeat, color: c.goldColor, size: 32.r),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextApp(
                  text: due == 0
                      ? 'أحسنت! لا مراجعات مستحقة اليوم'
                      : 'عندك $due ${due == 1 ? 'مقطع' : 'مقاطع'} للمراجعة اليوم',
                  color: Colors.white,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                ),
                SizedBox(height: 4.h),
                TextApp(
                  text: 'إجمالي المقاطع: $total',
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 12.sp,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, ThemeColors c) => Padding(
    padding: EdgeInsets.only(bottom: 10.h),
    child: TextApp(
      text: text,
      color: c.primaryColor,
      fontSize: 16.sp,
      fontWeight: FontWeight.bold,
    ),
  );

  Widget _itemCard(HifzReviewItem item, ThemeColors c, {required bool isDue}) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: c.cardBackgroundColor,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isDue ? c.goldColor : c.outlineColor,
          width: isDue ? 1.4 : 1,
        ),
      ),
      child: ListTile(
        onTap: () {
          HapticFeedback.selectionClick();
          controller.startSession(item);
          Get.to(() => const HifzReviewSessionView());
        },
        title: TextApp(
          text: controller.surahLabel(item),
          color: c.textColor,
          fontSize: 15.sp,
          fontWeight: FontWeight.bold,
        ),
        subtitle: TextApp(
          text:
              'الآيات ${item.startAyah} - ${item.endAyah} • ${controller.dueLabel(item)}',
          color: c.textColor.withValues(alpha: 0.65),
          fontSize: 12.sp,
        ),
        trailing: IconButton(
          icon: Icon(
            Icons.delete_outline,
            color: c.textColor.withValues(alpha: 0.5),
          ),
          tooltip: 'حذف من المراجعة',
          onPressed: () => Get.defaultDialog(
            title: 'حذف المقطع',
            middleText:
                'سيُحذف جدول مراجعته ولا يمكن التراجع. هل تريد المتابعة؟',
            textConfirm: 'حذف',
            textCancel: 'إلغاء',
            onConfirm: () {
              controller.removeItem(item);
              Get.back();
            },
          ),
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, ThemeColors c) {
    Get.bottomSheet(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: c.cardBackgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: SafeArea(
            child: Obx(() {
              final meta = SurahMetas.byId(controller.formSurahId.value);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextApp(
                    text: 'إضافة مقطع للمراجعة',
                    color: c.primaryColor,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 12.h),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: controller.formSurahId.value,
                    items: [
                      for (final s in SurahMetas.all)
                        DropdownMenuItem(
                          value: s.id,
                          child: TextApp(
                            text: '${s.id}. ${s.arabicName}',
                            color: c.textColor,
                            fontSize: 14.sp,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) controller.setFormSurah(v);
                    },
                  ),
                  SizedBox(height: 8.h),
                  _stepper(
                    'من الآية',
                    controller.formStart.value,
                    c,
                    (v) => controller.setFormStart(v),
                    max: meta.verseCount,
                  ),
                  _stepper(
                    'إلى الآية',
                    controller.formEnd.value,
                    c,
                    (v) => controller.setFormEnd(v),
                    max: meta.verseCount,
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.primaryColor,
                        foregroundColor: c.backgroundColor,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                      ),
                      onPressed: () async {
                        if (await controller.addPassage()) Get.back();
                      },
                      child: TextApp(
                        text: 'إضافة',
                        color: c.backgroundColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _stepper(
    String label,
    int value,
    ThemeColors c,
    void Function(int) onChanged, {
    required int max,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextApp(text: label, color: c.textColor, fontSize: 14.sp),
        ),
        IconButton(
          icon: Icon(Icons.remove_circle_outline, color: c.primaryColor),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 44.w,
          child: Center(
            child: TextApp(
              text: '$value',
              color: c.goldColor,
              fontSize: 15.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: Icon(Icons.add_circle_outline, color: c.primaryColor),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
