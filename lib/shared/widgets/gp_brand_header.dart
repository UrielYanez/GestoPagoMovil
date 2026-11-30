import 'package:flutter/material.dart';
import '../../core/theme/gp_colors.dart';

class GpBrandLogo extends StatelessWidget {
  final double size;
  const GpBrandLogo({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: GpColors.accent,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Text(
        'GP',
        style: TextStyle(
          color: GpColors.accentForeground,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.40,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}
