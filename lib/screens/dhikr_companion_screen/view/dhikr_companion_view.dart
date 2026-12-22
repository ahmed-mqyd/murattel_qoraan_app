import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

import '../controller/dhikr_companion_controller.dart';

/// «رفيق الذكر»: بطاقة ذكر مع استماع وذكر آخر ومشغّل، ورابط الإعدادات.
class DhikrCompanionView extends GetView<DhikrCompanionController> {
  const DhikrCompanionView({super.key});

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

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
          text: 'رفيق الذكر 🌿',
          color: c.primaryColor,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.primaryColor),
          onPressed: Get.back,
        ),
        actions: [
          IconButton(
            tooltip: 'إعدادات رفيق الذكر',
            icon: Icon(Icons.tune_rounded, color: c.primaryColor),
            onPressed: () => Get.toNamed(Routes.spokenReminders),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Obx(() {
            final it = controller.item.value;
            if (it == null) return const SizedBox.shrink();
            return Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: c.outlineColor),
              ),
              child: Column(
                children: [
                  TextApp(
                    text: it.title,
                    color: c.goldColor,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    it.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.amiri(
                      fontSize: 24.sp,
                      height: 1.9,
                      color: c.textColor,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10.w,
                    runSpacing: 8.h,
                    children: [
                      FilledButton.icon(
                        onPressed: controller.hasAudio
                            ? controller.listen
                            : null,
                        icon: const Icon(Icons.headphones_rounded),
                        label: const Text('استمع'),
                      ),
                      OutlinedButton.icon(
                        onPressed: controller.next,
                        icon: const Icon(Icons.autorenew_rounded),
                        label: const Text('ذكر آخر'),
                      ),
                    ],
                  ),
                  if (!controller.hasAudio)
                    Padding(
                      padding: EdgeInsets.only(top: 10.h),
                      child: TextApp(
                        text: 'التسجيل الصوتي لهذا الذكر غير متوفر بعد.',
                        color: c.textColor.withValues(alpha: 0.6),
                        fontSize: 12.sp,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            );
          }),
          SizedBox(height: 16.h),
          _Player(controller: controller, audio: audio, fmt: _fmt),
          SizedBox(height: 16.h),
          TextApp(
            text:
                'تُرسل تذكيرات رفيق الذكر على مدار اليوم من الإعدادات، ولا يُشغَّل أي صوت إلا بضغطك على «استمع».',
            color: c.textColor.withValues(alpha: 0.65),
            fontSize: 12.sp,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    required this.controller,
    required this.audio,
    required this.fmt,
  });

  final DhikrCompanionController controller;
  final AudioController audio;
  final String Function(Duration) fmt;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Obx(() {
      if (audio.playingSelectionKey.value != 'dhikr_companion') {
        return const SizedBox.shrink();
      }
      final player = audio.audioPlayer;
      return Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: c.cardBackgroundColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: c.outlineColor),
        ),
        child: Column(
          children: [
            TextApp(
              text: audio.playingSurahName.value,
              color: c.textColor,
              fontWeight: FontWeight.bold,
            ),
            StreamBuilder<Duration?>(
              stream: player.durationStream,
              builder: (_, durSnap) {
                final total = durSnap.data ?? Duration.zero;
                return StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (_, posSnap) {
                    final pos = posSnap.data ?? Duration.zero;
                    final max = total.inMilliseconds.toDouble();
                    final value = pos.inMilliseconds.toDouble().clamp(
                      0.0,
                      max <= 0 ? 1.0 : max,
                    );
                    return Column(
                      children: [
                        Slider(
                          value: value,
                          max: max <= 0 ? 1.0 : max,
                          activeColor: c.goldColor,
                          onChanged: max <= 0
                              ? null
                              : (v) => player.seek(
                                  Duration(milliseconds: v.toInt()),
                                ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextApp(text: fmt(pos), fontSize: 12.sp),
                            TextApp(text: fmt(total), fontSize: 12.sp),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 40.sp,
                  color: c.primaryColor,
                  icon: Icon(
                    audio.isPlaying.value
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded,
                  ),
                  onPressed: controller.togglePlayPause,
                ),
                IconButton(
                  iconSize: 32.sp,
                  color: c.primaryColor,
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: controller.stop,
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}
