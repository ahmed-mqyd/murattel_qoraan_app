import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/services/explanation_speech.dart';
import 'package:murattel_qoraan_app/core/services/mushaf_page_layout.dart';
import 'package:murattel_qoraan_app/core/services/tafsir_service.dart';
import 'package:murattel_qoraan_app/core/theme/app_theme.dart';
import 'package:murattel_qoraan_app/core/widgets/app_states.dart';

import '../../controller/mushaf_page_controller.dart';
import 'ayah_card_sheet.dart';
import 'mushaf_frame.dart';

/// ما يُفعل بآية: استماع، علامة، بطاقة، نسخ، وتفسيرها وترجمتها.
class AyahSheet extends StatefulWidget {
  const AyahSheet({super.key, required this.ayah});

  final PageAyah ayah;

  @override
  State<AyahSheet> createState() => _AyahSheetState();
}

class _AyahSheetState extends State<AyahSheet> {
  final MushafPageController controller = Get.find();
  late Future<List<String>> _tafsir = TafsirService.surah(widget.ayah.surahId);

  PageAyah get ayah => widget.ayah;
  String get _surah => controller.surahName(ayah.surahId);

  double get _scale => controller.zoom.value.clamp(1.0, 1.6);

  @override
  void dispose() {
    ExplanationSpeech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = mushafColors(context);
    return DefaultTabController(
      length: 2,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (context, scroll) => DecoratedBox(
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.line, width: 1.4),
          ),
          child: NestedScrollView(
            controller: scroll,
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(child: _header(colors)),
            ],
            body: TabBarView(
              children: [_tafsirTab(colors), _translationTab(colors)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(MushafColors colors) => Directionality(
    textDirection: TextDirection.rtl,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: colors.line.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          MushafPlaque(
            text: '$_surah • الآية ${arabicDigits(ayah.ayah)}',
            colors: colors,
          ),
          const SizedBox(height: 10),
          MushafFrame(
            colors: colors,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  ayah.text,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: GoogleFonts.amiriQuran(
                    fontSize: 20 * _scale,
                    height: 2,
                    color: colors.ink,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _actions(colors),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: colors.highlight,
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.all(4),
            child: TabBar(
              dividerHeight: 0,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppColors.primaryContainerLight,
                borderRadius: BorderRadius.circular(20),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: colors.ink,
              tabs: const [
                Tab(height: 36, text: 'التفسير الميسر'),
                Tab(height: 36, text: 'الترجمة'),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actions(MushafColors colors) {
    Widget action(IconData icon, String label, VoidCallback onTap) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            CircleAvatar(
              backgroundColor: colors.highlight,
              child: Icon(icon, color: colors.accent),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: colors.ink)),
          ],
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        action(Icons.play_arrow_rounded, 'استماع', () {
          Navigator.pop(context);
          controller.playAyah(ayah.surahId, ayah.ayah);
        }),
        Obx(
          () => action(
            controller.isFavorite(ayah)
                ? Icons.bookmark
                : Icons.bookmark_border,
            'علامة',
            () => controller.toggleFavorite(ayah),
          ),
        ),
        action(Icons.image_outlined, 'بطاقة', () {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => AyahCardSheet(
              ayahText: ayah.text,
              surahName: _surah,
              ayahNumber: ayah.ayah,
            ),
          );
        }),
        action(Icons.copy_rounded, 'نسخ', () {
          Clipboard.setData(
            ClipboardData(text: '${ayah.text} [$_surah: ${ayah.ayah}]'),
          );
          Navigator.pop(context);
        }),
      ],
    );
  }

  /// زر «استمع للشرح» أعلى بطاقة النص.
  Widget _listen(
    MushafColors colors,
    String key,
    String text,
    String language,
  ) => Align(
    alignment: Alignment.centerRight,
    child: Obx(() {
      final active = ExplanationSpeech.speaking.value == key;
      return TextButton.icon(
        onPressed: () =>
            ExplanationSpeech.toggle(key, text, language: language),
        icon: Icon(
          active ? Icons.stop_circle : Icons.volume_up_rounded,
          color: colors.accent,
        ),
        label: Text(
          active ? 'إيقاف' : 'استمع للشرح',
          style: TextStyle(color: colors.accent),
        ),
      );
    }),
  );

  Widget _textCard(MushafColors colors, Widget child) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.line.withValues(alpha: 0.4)),
        ),
        child: child,
      ),
    ],
  );

  Widget _translationTab(MushafColors colors) => _textCard(
    colors,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _listen(colors, 'en', controller.translationOf(ayah), 'en-US'),
        Text(
          controller.translationOf(ayah),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.linear(_scale),
          style: TextStyle(fontSize: 16, height: 1.7, color: colors.ink),
        ),
      ],
    ),
  );

  Widget _tafsirTab(MushafColors colors) => FutureBuilder<List<String>>(
    future: _tafsir,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const AppLoading();
      }
      final texts = snapshot.data;
      if (texts == null || texts.length < ayah.ayah) {
        return AppMessageState(
          icon: Icons.wifi_off,
          message: 'تعذر تحميل التفسير، تحقق من الإنترنت.',
          actionLabel: 'إعادة المحاولة',
          onAction: () => setState(() {
            _tafsir = TafsirService.surah(ayah.surahId);
          }),
        );
      }
      final tafsir = texts[ayah.ayah - 1];
      return _textCard(
        colors,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _listen(colors, 'ar', tafsir, 'ar-SA'),
            Text(
              tafsir,
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.linear(_scale),
              style: GoogleFonts.amiri(
                fontSize: 18,
                height: 1.95,
                color: colors.ink,
              ),
            ),
          ],
        ),
      );
    },
  );
}
