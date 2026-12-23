import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:murattel_qoraan_app/core/theme/theme_service.dart';

/// بطاقة التطبيق القياسية: خلفية وإطار وزوايا موحّدة، وقابلة للضغط اختيارياً.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding,
    this.margin,
    this.highlighted = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// إطار ذهبي للعنصر النشط.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final radius = BorderRadius.circular(14.r);
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: c.cardBackgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: highlighted ? c.goldColor : c.outlineColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ),
      ),
    );
  }
}
