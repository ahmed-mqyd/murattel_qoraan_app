import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:murattel_qoraan_app/core/theme/app_theme.dart';

/// ألوان صفحة المصحف: هوية التطبيق (زمردي وذهبي على ورق كريمي).
typedef MushafColors = ({
  Color background,
  Color paper,
  Color ink,

  /// أرضية شريط الإطار وزخرفته.
  Color band,
  Color motif,

  /// حدود اللوحات والخطوط.
  Color line,

  /// الأيقونات والعناصر المختارة.
  Color accent,

  /// تظليل الآية.
  Color highlight,
});

MushafColors mushafColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? (
        background: AppColors.backgroundDark,
        paper: const Color(0xFF052219),
        ink: const Color(0xFFE2E2E5),
        band: const Color(0xFF064E3B),
        motif: AppColors.secondaryLight,
        line: AppColors.secondaryLight,
        accent: const Color(0xFFA0D1BC),
        highlight: AppColors.secondaryLight.withValues(alpha: 0.28),
      )
    : (
        background: const Color(0xFFFDFBF7),
        paper: const Color(0xFFFFFDF7),
        ink: const Color(0xFF1A1C1E),
        band: AppColors.primaryContainerLight,
        motif: AppColors.secondaryLight,
        line: AppColors.secondaryLight,
        accent: AppColors.primaryLight,
        highlight: AppColors.secondaryLight.withValues(alpha: 0.22),
      );

/// إطار الصفحة المزخرف.
class MushafFrame extends StatelessWidget {
  const MushafFrame({super.key, required this.colors, required this.child});

  final MushafColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FramePainter(colors),
    child: Padding(
      padding: EdgeInsets.all(_FramePainter.width + 4),
      child: child,
    ),
  );
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.colors);

  static const double width = 11;
  final MushafColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Offset.zero & size;
    final inner = outer.deflate(width);
    canvas.drawRect(outer, Paint()..color = colors.band);
    canvas.drawRect(inner, Paint()..color = colors.paper);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = colors.line;
    canvas
      ..drawRect(outer.deflate(0.7), line)
      ..drawRect(inner, line)
      ..drawRect(inner.deflate(3), line..strokeWidth = 0.6);

    // زخرفة الشريط: معيّنات متتابعة بينها نقاط
    final fill = Paint()..color = colors.motif;
    const step = 16.0;
    const half = width / 2;
    void motif(Offset c) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - 3.6)
          ..lineTo(c.dx + 3.6, c.dy)
          ..lineTo(c.dx, c.dy + 3.6)
          ..lineTo(c.dx - 3.6, c.dy)
          ..close(),
        fill,
      );
      canvas.drawCircle(c, 1.1, Paint()..color = colors.band);
    }

    final columns = ((size.width - width) / step).floor();
    final rows = ((size.height - width) / step).floor();
    for (var i = 0; i <= columns; i++) {
      final x = half + i * (size.width - width) / columns;
      motif(Offset(x, half));
      motif(Offset(x, size.height - half));
    }
    for (var i = 1; i < rows; i++) {
      final y = half + i * (size.height - width) / rows;
      motif(Offset(half, y));
      motif(Offset(size.width - half, y));
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.colors != colors;
}

/// لوحة صغيرة ذات طرفين مدببين (اسم السورة، الجزء، رقم الصفحة).
class MushafPlaque extends StatelessWidget {
  const MushafPlaque({super.key, required this.text, required this.colors});

  final String text;
  final MushafColors colors;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: colors.paper,
      shape: StadiumBorder(side: BorderSide(color: colors.line, width: 1.4)),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 1),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: GoogleFonts.amiri(
          fontSize: 13.sp,
          height: 1.5,
          fontWeight: FontWeight.bold,
          color: colors.accent,
        ),
      ),
    ),
  );
}

const List<String> _juzNames = [
  'الأول',
  'الثاني',
  'الثالث',
  'الرابع',
  'الخامس',
  'السادس',
  'السابع',
  'الثامن',
  'التاسع',
  'العاشر',
  'الحادي عشر',
  'الثاني عشر',
  'الثالث عشر',
  'الرابع عشر',
  'الخامس عشر',
  'السادس عشر',
  'السابع عشر',
  'الثامن عشر',
  'التاسع عشر',
  'العشرون',
  'الحادي والعشرون',
  'الثاني والعشرون',
  'الثالث والعشرون',
  'الرابع والعشرون',
  'الخامس والعشرون',
  'السادس والعشرون',
  'السابع والعشرون',
  'الثامن والعشرون',
  'التاسع والعشرون',
  'الثلاثون',
];

String juzTitle(int juz) => 'الجزء ${_juzNames[juz - 1]}';
