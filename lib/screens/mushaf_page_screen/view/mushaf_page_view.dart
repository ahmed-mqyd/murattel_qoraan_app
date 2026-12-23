import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/routes/app_routes.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_pages.dart';
import 'package:murattel_qoraan_app/core/text_app/text_app.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

import '../controller/mushaf_page_controller.dart';

const _gold = Color(0xFFC5A059);

/// ألوان الورق والحبر نهاراً وليلاً.
({Color paper, Color ink, Color frame}) _palette(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? (
        paper: const Color(0xFF0B1F18),
        ink: const Color(0xFFE8E2CF),
        frame: const Color(0xFF3E6B59),
      )
    : (
        paper: const Color(0xFFFBF5E6),
        ink: const Color(0xFF1C1A14),
        frame: const Color(0xFF064E3B),
      );

class MushafPageView extends GetView<MushafPageController> {
  const MushafPageView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = _palette(context);
    return Scaffold(
      backgroundColor: colors.paper,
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
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: PageView.builder(
                        controller: controller.pages,
                        onPageChanged: controller.onPageChanged,
                        itemCount: kMushafPageCount,
                        itemBuilder: (context, index) =>
                            _Sheet(number: index + 1),
                      ),
                    ),
                  ),
                ],
              ),
              Obx(
                () => controller.isPlayingHere
                    ? Positioned(
                        bottom: 0,
                        left: 8.w,
                        child: IconButton(
                          tooltip: 'إيقاف التلاوة',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.stop_circle, color: colors.frame),
                          onPressed: controller.stop,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Toolbar extends GetView<MushafPageController> {
  const _Toolbar({required this.colors});

  final ({Color paper, Color ink, Color frame}) colors;

  @override
  Widget build(BuildContext context) => Material(
    color: colors.frame,
    child: Row(
      children: [
        const BackButton(color: Colors.white),
        Expanded(
          child: TextApp(
            text: 'المصحف',
            color: Colors.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        IconButton(
          tooltip: 'الانتقال إلى صفحة',
          icon: const Icon(Icons.find_in_page, color: Colors.white),
          onPressed: () => _askPage(context),
        ),
      ],
    ),
  );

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
    if (number != null) {
      controller.pages.jumpToPage(number.clamp(1, kMushafPageCount) - 1);
    }
  }
}

/// ورقة واحدة: رأس (السورة والجزء) ثم الآيات ثم رقم الصفحة.
class _Sheet extends GetView<MushafPageController> {
  const _Sheet({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final colors = _palette(context);
    final page = controller.pageAt(number);
    final header = TextApp.style(color: colors.frame, fontSize: 12.sp);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: controller.toggleChrome,
      child: Padding(
        padding: EdgeInsets.all(8.r),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(page.blocks.first.surahName, style: header),
                Text('الجزء ${arabicDigits(page.juz)}', style: header),
              ],
            ),
            SizedBox(height: 4.h),
            Expanded(
              child: Container(
                padding: EdgeInsets.all(3.r),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.frame, width: 2),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  decoration: BoxDecoration(border: Border.all(color: _gold)),
                  child: _PageText(page: page, ink: colors.ink),
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Text(arabicDigits(number), style: header),
          ],
        ),
      ),
    );
  }
}

/// نص الصفحة بأكبر خط يملأ الإطار دون تمرير.
class _PageText extends StatefulWidget {
  const _PageText({required this.page, required this.ink});

  final MushafPage page;
  final Color ink;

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

  TextStyle _style(double size) => GoogleFonts.amiri(
    fontSize: size,
    height: 1.9,
    letterSpacing: 0,
    wordSpacing: 0,
    color: widget.ink,
  );

  double _bannerHeight(double size) => size * 2.2;

  String _ayahText(PageAyah a) => '${a.text} ﴿${arabicDigits(a.ayah)}﴾ ';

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
        // ضمان: لو زاد النص عن القياس تُصغَّر الصفحة كلها ولا تفيض
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: box.maxWidth,
              child: Obx(() => _content(context, size, controller.playingAyah)),
            ),
          ),
        );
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
                border: Border.all(color: _gold, width: 2),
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
                        ? TextStyle(
                            backgroundColor: _gold.withValues(alpha: 0.3),
                          )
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
    final surah = widget.page.blocks
        .firstWhere((b) => b.surahId == ayah.surahId)
        .surahName;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text('$surah — الآية ${arabicDigits(ayah.ayah)}')),
            ListTile(
              leading: const Icon(Icons.play_arrow),
              title: const Text('استماع من هذه الآية'),
              onTap: () {
                Navigator.pop(sheet);
                controller.playFrom(widget.page.number, ayah);
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('التفسير والعلامة (وضع القراءة)'),
              onTap: () {
                Navigator.pop(sheet);
                Get.toNamed(
                  Routes.mushafReader,
                  arguments: {
                    'id': ayah.surahId,
                    'name': surah,
                    'initialAyahIndex': ayah.ayah - 1,
                  },
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('نسخ الآية'),
              onTap: () {
                Navigator.pop(sheet);
                Clipboard.setData(
                  ClipboardData(text: '${ayah.text} [$surah: ${ayah.ayah}]'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
