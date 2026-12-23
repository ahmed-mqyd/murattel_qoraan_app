import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/services/audio_download_service.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

import '../controller/mushaf_page_controller.dart';
import 'widgets/ayah_sheet.dart';
import 'widgets/mushaf_frame.dart';

class MushafPageView extends GetView<MushafPageController> {
  const MushafPageView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = mushafColors(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const AppLoading();
          if (controller.loadFailed.value) {
            return AppMessageState(
              icon: Icons.error_outline,
              message: 'تعذر فتح المصحف',
              actionLabel: 'إعادة المحاولة',
              onAction: controller.load,
            );
          }
          return Stack(
            children: [
              // الشريط فوق الصفحة لا عليها: يأخذ مكانه فتتكيّف الصفحة تحته
              Column(
                children: [
                  Obx(
                    () => controller.chromeVisible.value
                        ? _Toolbar(colors: colors)
                        : const SizedBox.shrink(),
                  ),
                  Expanded(
                    // المصحف يُقلَّب من اليمين إلى اليسار في كل لغات الواجهة
                    child: Listener(
                      onPointerDown: controller.pointerDown,
                      onPointerMove: controller.pointerMove,
                      onPointerUp: controller.pointerUp,
                      onPointerCancel: controller.pointerUp,
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Obx(
                          () => PageView.builder(
                            controller: controller.pages,
                            physics: controller.pinching.value
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            onPageChanged: controller.onPageChanged,
                            itemCount: kMushafPageCount,
                            itemBuilder: (context, index) =>
                                _Sheet(number: index + 1),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Obx(
                    () => controller.chromeVisible.value
                        ? _PlayerBar(colors: colors)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// الشريط العلوي: رجوع، والسورة وموضعها في الوسط، وتحميل وخيارات القراءة.
class _Toolbar extends GetView<MushafPageController> {
  const _Toolbar({required this.colors});

  final MushafColors colors;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
    child: Row(
      textDirection: TextDirection.rtl,
      children: [
        _circle(
          tooltip: 'رجوع',
          onPressed: Get.back,
          child: Icon(Icons.arrow_back_ios_new_rounded, color: colors.accent),
        ),
        SizedBox(width: 44.r + 8.w),
        Expanded(child: Obx(_title)),
        Obx(() => _download(context)),
        SizedBox(width: 8.w),
        _circle(
          tooltip: 'حجم الخط والانتقال',
          onPressed: () => _showOptions(context),
          child: Icon(Icons.tune_rounded, color: colors.accent),
        ),
      ],
    ),
  );

  Widget _title() {
    final number = controller.page.value;
    final juz = controller.pageAt(number).juz;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextApp(
          text: controller.surahName(controller.surahId.value),
          color: colors.accent,
          fontSize: 17.sp,
          fontWeight: FontWeight.bold,
        ),
        TextApp(
          text: '${juzTitle(juz)} • صفحة ${arabicDigits(number)}',
          color: colors.ink.withValues(alpha: 0.6),
          fontSize: 11.sp,
        ),
      ],
    );
  }

  Widget _circle({
    required String tooltip,
    required VoidCallback onPressed,
    required Widget child,
  }) => SizedBox.square(
    dimension: 44.r,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      iconSize: 20.r,
      style: IconButton.styleFrom(
        backgroundColor: colors.paper,
        side: BorderSide(color: colors.line.withValues(alpha: 0.45)),
      ),
      onPressed: onPressed,
      icon: child,
    ),
  );

  Widget _download(BuildContext context) {
    if (controller.isDownloading.value) {
      return _circle(
        tooltip: 'جاري التحميل',
        onPressed: () {},
        child: SizedBox.square(
          dimension: 20.r,
          child: CircularProgressIndicator(
            value: controller.downloadProgress.value,
            color: colors.accent,
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    final done =
        controller.downloadState.value == SurahDownloadState.downloaded;
    return _circle(
      tooltip: done ? 'حذف تلاوة السورة' : 'تحميل تلاوة السورة',
      onPressed: done ? () => _confirmDelete(context) : controller.download,
      child: Icon(
        done ? Icons.download_done_rounded : Icons.cloud_download_outlined,
        color: done ? colors.line : colors.accent,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('حذف التلاوة المحمّلة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (yes == true) await controller.deleteDownload();
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheet) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20.r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextApp(
                  text: 'حجم الخط',
                  color: colors.accent,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                ),
                Obx(
                  () => Row(
                    children: [
                      Text('أ', style: TextStyle(color: colors.ink)),
                      Expanded(
                        child: Slider(
                          value: controller.zoom.value,
                          min: MushafPageController.minZoom,
                          max: MushafPageController.maxZoom,
                          activeColor: colors.accent,
                          label: '${(controller.zoom.value * 100).round()}٪',
                          onChanged: controller.setZoom,
                        ),
                      ),
                      Text(
                        'أ',
                        style: TextStyle(color: colors.ink, fontSize: 24),
                      ),
                    ],
                  ),
                ),
                Align(
                  child: TextButton(
                    onPressed: () => controller.setZoom(1),
                    child: Text(
                      'ملاءمة الصفحة',
                      style: TextStyle(color: colors.accent),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.find_in_page, color: colors.accent),
                  title: Text(
                    'الانتقال إلى صفحة',
                    style: TextStyle(color: colors.ink),
                  ),
                  onTap: () {
                    Navigator.pop(sheet);
                    _askPage(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _askPage(BuildContext context) async {
    var typed = '';
    final number = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(hintText: '1 - $kMushafPageCount'),
          onChanged: (v) => typed = v,
          onSubmitted: (v) => Navigator.pop(dialog, int.tryParse(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, int.tryParse(typed)),
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    if (number != null) controller.jumpTo(number);
  }
}

/// أزرار التلاوة أسفل الصفحة.
class _PlayerBar extends GetView<MushafPageController> {
  const _PlayerBar({required this.colors});

  final MushafColors colors;

  @override
  Widget build(BuildContext context) => Obx(() {
    final audio = controller.audio;
    final busy = audio.isAudioLoading.value;
    final playing = audio.isPlaying.value;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'الآية السابقة',
          icon: Icon(Icons.skip_next, color: colors.accent),
          onPressed: audio.playPrevious,
        ),
        IconButton(
          tooltip: playing ? 'إيقاف مؤقت' : 'استماع',
          iconSize: 40,
          icon: busy
              ? SizedBox.square(
                  dimension: 32,
                  child: CircularProgressIndicator(color: colors.accent),
                )
              : Icon(
                  playing ? Icons.pause_circle : Icons.play_circle,
                  color: colors.accent,
                ),
          onPressed: controller.togglePlay,
        ),
        IconButton(
          tooltip: 'الآية التالية',
          icon: Icon(Icons.skip_previous, color: colors.accent),
          onPressed: audio.playNext,
        ),
      ],
    );
  });
}

/// ورقة واحدة: إطار، وفيه اسم السورة والجزء ثم الآيات ثم رقم الصفحة.
class _Sheet extends GetView<MushafPageController> {
  const _Sheet({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final colors = mushafColors(context);
    final page = controller.pageAt(number);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: controller.toggleChrome,
      child: Padding(
        padding: EdgeInsets.all(6.r),
        child: MushafFrame(
          colors: colors,
          child: Column(
            children: [
              Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MushafPlaque(text: juzTitle(page.juz), colors: colors),
                  MushafPlaque(
                    text: page.blocks.first.surahName,
                    colors: colors,
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w),
                  child: _PageText(page: page, colors: colors),
                ),
              ),
              MushafPlaque(text: arabicDigits(number), colors: colors),
            ],
          ),
        ),
      ),
    );
  }
}

/// نص الصفحة بأكبر خط يملأ الإطار دون تمرير.
class _PageText extends StatefulWidget {
  const _PageText({required this.page, required this.colors});

  final MushafPage page;
  final MushafColors colors;

  @override
  State<_PageText> createState() => _PageTextState();
}

class _PageTextState extends State<_PageText> {
  final MushafPageController controller = Get.find();
  final List<LongPressGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  TextStyle _style(double size) => GoogleFonts.amiriQuran(
    fontSize: size,
    height: 1.95,
    letterSpacing: 0,
    wordSpacing: 0,
    color: widget.colors.ink,
  );

  double _bannerHeight(double size) => size * 2.2;

  String _ayahText(PageAyah a) => '${a.text} \u06DD${arabicDigits(a.ayah)} ';

  /// بحث ثنائي عن أكبر حجم خط يتسع له الإطار.
  double _fit(Size box, TextScaler scaler) {
    // القياس بنفس النمط المرسوم: نص Text يرث خصائص من النمط الافتراضي
    final base = DefaultTextStyle.of(context).style;
    var low = 8.0, high = 34.0;
    for (var i = 0; i < 8; i++) {
      final size = (low + high) / 2;
      var height = 0.0;
      for (final block in widget.page.blocks) {
        if (block.startsSurah) height += _bannerHeight(size);
        for (final text in [
          if (block.basmala != null) block.basmala!,
          block.ayahs.map(_ayahText).join(),
        ]) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: base.merge(_style(size))),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
            textScaler: scaler,
          )..layout(maxWidth: box.width);
          height += painter.height;
          painter.dispose();
        }
      }
      height <= box.height ? low = size : high = size;
    }
    return low;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FutureBuilder<void>(
      // القياس يُعاد بعد تحميل الخط
      future: GoogleFonts.pendingFonts([_style(20)]),
      builder: (context, _) {
        // حجم الخط محسوب ليملأ الصفحة، فلا يُضاعَف بإعداد النظام
        const scaler = TextScaler.noScaling;
        final size = _fit(box.biggest, scaler);
        return Obx(() {
          final zoom = controller.zoom.value;
          final text = _content(
            context,
            size * zoom,
            controller.playingAyah ?? controller.selected.value,
          );
          // مكبَّرة: تُمرَّر رأسياً
          if (zoom > 1) return SingleChildScrollView(child: text);
          // ضمان: لو زاد النص عن القياس تُصغَّر الصفحة كلها ولا تفيض
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: box.maxWidth, child: text),
            ),
          );
        });
      },
    ),
  );

  Widget _content(BuildContext context, double size, PageAyah? playing) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in widget.page.blocks) ...[
          if (block.startsSurah)
            Container(
              height: _bannerHeight(size),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: widget.colors.line, width: 1.6),
                color: widget.colors.highlight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                block.surahName,
                textScaler: TextScaler.noScaling,
                style: _style(size).copyWith(height: 1.2),
              ),
            ),
          if (block.basmala != null)
            Text(
              block.basmala!,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
              style: _style(size),
            ),
          Text.rich(
            TextSpan(
              style: _style(size),
              children: [
                for (final ayah in block.ayahs)
                  TextSpan(
                    text: _ayahText(ayah),
                    style: ayah == playing
                        ? TextStyle(backgroundColor: widget.colors.highlight)
                        : null,
                    recognizer: _longPress(context, ayah),
                  ),
              ],
            ),
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            textScaler: TextScaler.noScaling,
          ),
        ],
      ],
    );
  }

  LongPressGestureRecognizer _longPress(BuildContext context, PageAyah ayah) {
    final recognizer = LongPressGestureRecognizer()
      ..onLongPress = () => _showActions(context, ayah);
    _recognizers.add(recognizer);
    return recognizer;
  }

  void _showActions(BuildContext context, PageAyah ayah) {
    HapticFeedback.selectionClick();
    controller.select(ayah);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => AyahSheet(ayah: ayah),
    );
  }
}
