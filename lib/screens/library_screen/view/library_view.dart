import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:murattel_qoraan_app/core/controllers/audio_controller.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/playback_queue.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';
import '../controller/library_controller.dart';

/// تبويب «مكتبتي»: السور المحمّلة والمشغّل المصغّر وإعدادات التشغيل.
class LibraryView extends GetView<LibraryController> {
  const LibraryView({super.key});

  static String _ar(Object n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().replaceAllMapped(
      RegExp(r'\d'),
      (m) => d[int.parse(m[0]!)],
    );
  }

  Future<void> _openDownloads() async {
    await Get.toNamed(Routes.downloads);
    await controller.refreshTracks();
  }

  Future<void> _confirmDelete() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('حذف من الجهاز'),
        content: Text(
          'تُحذف ملفات ${_ar(controller.selected.length)} من السور المحددة، '
          'ويمكن تحميلها من جديد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok ?? false) await controller.deleteSelected();
  }

  /// البحث، ومتابعة آخر استماع، وشريط التحديد.
  Widget _header(ThemeColors c) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
      child: Obx(() {
        if (controller.tracks.isEmpty) return const SizedBox.shrink();
        final last = controller.resumeTrack;
        return Column(
          children: [
            TextField(
              textDirection: TextDirection.rtl,
              onChanged: (v) => controller.query.value = v,
              style: TextStyle(color: c.textColor),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'ابحث باسم السورة أو القارئ',
                hintTextDirection: TextDirection.rtl,
                prefixIcon: Icon(Icons.search, color: c.goldColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
            if (controller.selected.isNotEmpty)
              Row(
                children: [
                  Expanded(
                    child: TextApp(
                      text: 'المحدد: ${_ar(controller.selected.length)}',
                      color: c.textColor,
                    ),
                  ),
                  TextButton(
                    onPressed: controller.selected.clear,
                    child: const Text('إلغاء'),
                  ),
                  IconButton(
                    tooltip: 'حذف المحدد',
                    icon: const Icon(Icons.delete_outline),
                    color: c.primaryColor,
                    onPressed: _confirmDelete,
                  ),
                ],
              )
            else if (last != null && controller.currentKey.value.isEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.history, color: c.goldColor),
                title: TextApp(
                  text: 'تابع: ${last.title} — ${last.reciter.arabicName}',
                  color: c.textColor,
                  fontSize: 13.sp,
                ),
                onTap: controller.resumeLast,
              ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final audio = Get.find<AudioController>();
    return Scaffold(
      backgroundColor: c.backgroundColor,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
            child: Row(
              children: [
                Expanded(
                  child: TextApp(
                    text: 'مكتبتي',
                    color: c.primaryColor,
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  tooltip: 'إعدادات التشغيل',
                  icon: Icon(Icons.tune_rounded, color: c.primaryColor),
                  onPressed: () => _settings(context),
                ),
                IconButton(
                  tooltip: 'تحميل سور',
                  icon: Icon(Icons.download_rounded, color: c.primaryColor),
                  onPressed: _openDownloads,
                ),
              ],
            ),
          ),
          _header(c),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(
                  child: CircularProgressIndicator(color: c.goldColor),
                );
              }
              if (controller.tracks.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.library_music_outlined,
                          size: 56.r,
                          color: c.goldColor,
                        ),
                        SizedBox(height: 12.h),
                        TextApp(
                          text:
                              'لا توجد سور محمّلة بعد. حمّل سورة لتستمع دون اتصال.',
                          color: c.textColor.withValues(alpha: 0.75),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 12.h),
                        FilledButton.icon(
                          onPressed: _openDownloads,
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('تحميل سور'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final current = controller.currentKey.value;
              final visible = controller.visibleTracks;
              final selected = controller.selected.toSet();
              return RefreshIndicator(
                onRefresh: controller.refreshTracks,
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final t = visible[i];
                    final active = t.key == current;
                    final marked = selected.contains(t.key);
                    return Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      decoration: BoxDecoration(
                        color: c.cardBackgroundColor,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: active ? c.goldColor : c.outlineColor,
                        ),
                      ),
                      child: ListTile(
                        onTap: () => selected.isEmpty
                            ? controller.playAt(controller.tracks.indexOf(t))
                            : controller.toggleSelected(t),
                        onLongPress: () => controller.toggleSelected(t),
                        selected: marked,
                        leading: Icon(
                          marked
                              ? Icons.check_circle
                              : active
                              ? Icons.graphic_eq_rounded
                              : Icons.play_circle_outline_rounded,
                          color: c.goldColor,
                        ),
                        title: TextApp(
                          text: t.title,
                          color: c.textColor,
                          fontWeight: FontWeight.bold,
                        ),
                        subtitle: TextApp(
                          text: t.reciter.arabicName,
                          color: c.textColor.withValues(alpha: 0.65),
                          fontSize: 12.sp,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ),
          Obx(() {
            final track = controller.currentTrack;
            if (track == null ||
                audio.playingSelectionKey.value != LibraryController.audioKey) {
              return const SizedBox.shrink();
            }
            final times = controller.timesEach.value;
            final counter = times == 1
                ? ''
                : ' • المرة ${_ar(controller.playCount.value)}'
                      '${times == PlaybackQueue.infinite ? '' : ' من ${_ar(times)}'}';
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: c.cardBackgroundColor,
                border: Border(top: BorderSide(color: c.outlineColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextApp(
                          text: track.title,
                          color: c.textColor,
                          fontWeight: FontWeight.bold,
                        ),
                        TextApp(
                          text: '${track.reciter.arabicName}$counter',
                          color: c.textColor.withValues(alpha: 0.65),
                          fontSize: 11.sp,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'السابق',
                    icon: const Icon(Icons.skip_previous_rounded),
                    color: c.primaryColor,
                    onPressed: controller.previous,
                  ),
                  IconButton(
                    tooltip: 'تشغيل أو إيقاف مؤقت',
                    iconSize: 36.r,
                    color: c.primaryColor,
                    icon: Icon(
                      audio.isPlaying.value
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                    ),
                    onPressed: controller.togglePlayPause,
                  ),
                  IconButton(
                    tooltip: 'التالي',
                    icon: const Icon(Icons.skip_next_rounded),
                    color: c.primaryColor,
                    onPressed: controller.next,
                  ),
                  IconButton(
                    tooltip: 'إيقاف',
                    icon: const Icon(Icons.stop_rounded),
                    color: c.primaryColor,
                    onPressed: controller.stop,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _settings(BuildContext context) {
    final c = ThemeColors.of(context);
    Widget label(String t) => Padding(
      padding: EdgeInsets.only(top: 14.h, bottom: 6.h),
      child: TextApp(
        text: t,
        color: c.primaryColor,
        fontWeight: FontWeight.bold,
      ),
    );
    Widget chips<T>(
      List<(T, String)> options,
      T selected,
      void Function(T) onSelected,
    ) => Wrap(
      spacing: 8.w,
      children: [
        for (final (value, text) in options)
          ChoiceChip(
            label: Text(text),
            selected: value == selected,
            onSelected: (_) => onSelected(value),
          ),
      ],
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.backgroundColor,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
          child: Obx(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label('التكرار'),
                chips(
                  const [
                    (RepeatScope.all, 'القائمة كلها'),
                    (RepeatScope.current, 'السورة الحالية'),
                    (RepeatScope.none, 'بلا تكرار'),
                  ],
                  controller.scope.value,
                  controller.setScope,
                ),
                label('مرات كل سورة'),
                chips(
                  const [
                    (1, '١'),
                    (2, '٢'),
                    (3, '٣'),
                    (5, '٥'),
                    (10, '١٠'),
                    (PlaybackQueue.infinite, 'بلا نهاية'),
                  ],
                  controller.timesEach.value,
                  controller.setTimesEach,
                ),
                label('فاصل بين السور (ثانية)'),
                chips(
                  const [(0, 'بلا'), (3, '٣'), (5, '٥'), (10, '١٠')],
                  controller.gapSeconds.value,
                  controller.setGap,
                ),
                label('السرعة'),
                chips(
                  const [
                    (0.75, '٠٫٧٥'),
                    (1.0, '١'),
                    (1.25, '١٫٢٥'),
                    (1.5, '١٫٥'),
                    (2.0, '٢'),
                  ],
                  controller.speed.value,
                  controller.setSpeed,
                ),
                label('مؤقت النوم (دقيقة)'),
                chips(
                  const [
                    (0, 'متوقف'),
                    (10, '١٠'),
                    (20, '٢٠'),
                    (30, '٣٠'),
                    (60, '٦٠'),
                  ],
                  controller.sleepMinutes.value,
                  controller.setSleep,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: c.goldColor,
                  value: controller.shuffle.value,
                  onChanged: controller.setShuffle,
                  title: TextApp(text: 'ترتيب عشوائي', color: c.textColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
