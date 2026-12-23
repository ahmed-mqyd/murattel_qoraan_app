import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/services/spaced_repetition.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/hifz_review_controller.dart';
import 'word_practice_sheet.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

/// جلسة مراجعة مقطع: إخفاء كلمات، استماع بمشغل بتكرار وسرعة وفاصل، تقييم ذاتي.
class HifzReviewSessionView extends GetView<HifzReviewController> {
  const HifzReviewSessionView({super.key});

  static const _levelLabels = ['ظاهر', '٢٥٪', '٥٠٪', '٧٥٪', 'مخفي'];

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return PopScope(
      onPopInvokedWithResult: (_, __) => controller.stopAudio(),
      child: Scaffold(
        backgroundColor: c.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Obx(() {
            final item = controller.active.value;
            return TextApp(
              text: item == null ? 'المراجعة' : controller.surahLabel(item),
              color: c.primaryColor,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            );
          }),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
            onPressed: Get.back,
          ),
        ),
        body: Obx(() {
          if (controller.isLoadingText.value) {
            return const AppLoading();
          }
          if (controller.loadFailed.value) {
            return Center(
              child: TextApp(
                text: 'تعذّر تحميل نص المقطع. تحقق من الاتصال وحاول مجدداً.',
                color: c.textColor.withValues(alpha: 0.8),
                textAlign: TextAlign.center,
              ),
            );
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
            children: [
              _levelSelector(c),
              SizedBox(height: 14.h),
              _passageCard(c),
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: controller.revealAll,
                  icon: Icon(Icons.visibility_outlined, color: c.goldColor),
                  label: TextApp(text: 'إظهار الكل', color: c.goldColor),
                ),
              ),
              SizedBox(height: 8.h),
              _player(c),
              SizedBox(height: 20.h),
              _ratingSection(c),
            ],
          );
        }),
      ),
    );
  }

  Widget _levelSelector(ThemeColors c) {
    return Obx(
      () => Wrap(
        spacing: 8.w,
        children: [
          for (var i = 0; i < _levelLabels.length; i++)
            ChoiceChip(
              label: TextApp(
                text: _levelLabels[i],
                fontSize: 12.sp,
                color: controller.hideLevel.value == i
                    ? c.backgroundColor
                    : c.textColor,
              ),
              selected: controller.hideLevel.value == i,
              selectedColor: c.primaryColor,
              backgroundColor: c.cardBackgroundColor,
              onSelected: (_) => controller.setHideLevel(i),
            ),
        ],
      ),
    );
  }

  Widget _passageCard(ThemeColors c) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: c.cardBackgroundColor.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: c.outlineColor),
        ),
        child: Obx(() {
          // قراءة المراقبات داخل Obx لإعادة البناء عند تغيير المستوى/الكشف
          controller.hideLevel.value;
          controller.revealed.length;
          return Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              for (var i = 0; i < controller.tokens.length; i++) _token(i, c),
            ],
          );
        }),
      ),
    );
  }

  Widget _token(int i, ThemeColors c) {
    final t = controller.tokens[i];
    final style = GoogleFonts.amiri(
      textStyle: TextStyle(
        fontSize: 22.sp,
        height: 1.8,
        color: t.isMarker ? c.goldColor : c.textColor,
        fontWeight: t.isMarker ? FontWeight.bold : FontWeight.w600,
      ),
    );
    if (!controller.isHidden(i)) {
      if (t.isMarker) return Text(t.text, style: style);
      // الضغط المطوّل على كلمة ظاهرة يفتح تدريب نطق كلمات آيتها
      return GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          WordPracticeSheet.show(controller.active.value!.surahId, t.ayah);
        },
        child: Text(t.text, style: style),
      );
    }
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.reveal(i);
      },
      child: Container(
        width: (t.text.length * 11 + 14).w.clamp(36.w, 120.w),
        height: 30.h,
        decoration: BoxDecoration(
          color: c.goldColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  /// مشغل بأسلوب مشغل الموسيقى: تشغيل/إيقاف، السابق/التالي، تكرار، سرعة، فاصل.
  Widget _player(ThemeColors c) {
    final audio = Get.find<AudioController>();
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: c.cardBackgroundColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: c.goldColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Obx(() {
            final mine = audio.playingSelectionKey.value == 'hifz_review';
            final playing = mine && audio.isPlaying.value;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 30.r,
                  color: c.primaryColor,
                  icon: const Icon(Icons.skip_previous_rounded),
                  onPressed: mine ? controller.seekPrevious : null,
                ),
                SizedBox(width: 8.w),
                Container(
                  decoration: BoxDecoration(
                    color: c.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    iconSize: 36.r,
                    color: c.backgroundColor,
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    onPressed: controller.togglePlayPause,
                  ),
                ),
                SizedBox(width: 8.w),
                IconButton(
                  iconSize: 30.r,
                  color: c.primaryColor,
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: mine ? controller.seekNext : null,
                ),
              ],
            );
          }),
          Divider(color: c.outlineColor),
          Obx(
            () => _countRow(
              'تكرار كل آية',
              controller.repeatEach.value,
              c,
              controller.setRepeatEach,
              min: 1,
              max: 20,
              suffix: 'مرة',
            ),
          ),
          Obx(
            () => _countRow(
              'تكرار المقطع',
              controller.repeatPassage.value,
              c,
              controller.setRepeatPassage,
              min: 1,
              max: 5,
              suffix: 'مرة',
            ),
          ),
          Obx(
            () => _countRow(
              'الفاصل بين المقاطع',
              controller.gapSeconds.value,
              c,
              controller.setGap,
              min: 0,
              max: 10,
              suffix: 'ث',
            ),
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              Expanded(
                child: TextApp(
                  text: 'السرعة',
                  color: c.textColor,
                  fontSize: 14.sp,
                ),
              ),
              Obx(
                () => Wrap(
                  spacing: 6.w,
                  children: [
                    for (final v in HifzReviewController.speeds)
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
              ),
            ],
          ),
          SizedBox(height: 6.h),
          TextApp(
            text:
                'اضغط مطوّلاً على أي كلمة ظاهرة لتسمع نطقها وتكرّرها.\nيُطبَّق التكرار والفاصل عند بدء التشغيل من جديد.',
            color: c.textColor.withValues(alpha: 0.55),
            fontSize: 11.sp,
          ),
        ],
      ),
    );
  }

  Widget _countRow(
    String label,
    int value,
    ThemeColors c,
    void Function(int) onChanged, {
    required int min,
    required int max,
    required String suffix,
  }) {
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

  Widget _ratingSection(ThemeColors c) {
    Widget btn(String text, ReviewRating r, Color color) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 12.h),
          ),
          onPressed: () => controller.rate(r),
          child: TextApp(text: text, color: Colors.white, fontSize: 13.sp),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextApp(
          text: 'كيف كان استحضارك للمقطع؟',
          color: c.primaryColor,
          fontSize: 15.sp,
          fontWeight: FontWeight.bold,
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            btn('نسيت', ReviewRating.forgot, const Color(0xFFB3261E)),
            btn('صعب', ReviewRating.hard, const Color(0xFFB26A00)),
            btn('جيد', ReviewRating.good, const Color(0xFF2E7D32)),
            btn('سهل', ReviewRating.easy, const Color(0xFF00695C)),
          ],
        ),
      ],
    );
  }
}
