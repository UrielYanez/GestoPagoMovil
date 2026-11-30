import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/gp_theme.dart';

class GpServiceLogo extends StatelessWidget {
  final String? url;
  final String alt;
  final double size;

  const GpServiceLogo({
    super.key,
    required this.url,
    required this.alt,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.gpBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: (url != null && url!.trim().isNotEmpty)
          ? Image.network(
              url!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _fallback(context),
            )
          : _fallback(context),
    );
  }

  Widget _fallback(BuildContext context) {
    return Center(
      child: Icon(
        LucideIcons.receipt,
        size: size * 0.48,
        color: Colors.grey.shade700,
      ),
    );
  }
}
