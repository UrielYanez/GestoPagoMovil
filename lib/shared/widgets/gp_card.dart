import 'package:flutter/material.dart';
import '../../core/theme/gp_theme.dart';

class GpCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;

  const GpCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? context.gpSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? context.gpBorder),
      ),
      child: child,
    );
  }
}
