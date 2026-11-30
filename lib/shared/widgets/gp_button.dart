import 'package:flutter/material.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';

enum GpButtonVariant { primary, outline, danger, ghost }

class GpButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final GpButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool fullWidth;
  final bool compact;

  const GpButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GpButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.fullWidth = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: variant == GpButtonVariant.primary
                  ? GpColors.accentForeground
                  : context.gpForeground,
            ),
          )
        else if (icon != null)
          Icon(icon, size: compact ? 16 : 18),
        if (isLoading || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final minHeight = compact ? 38.0 : 48.0;
    final pad = EdgeInsets.symmetric(
      horizontal: compact ? 12 : 18,
      vertical: compact ? 8 : 12,
    );

    Widget btn;
    switch (variant) {
      case GpButtonVariant.primary:
        btn = ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            minimumSize: Size(fullWidth ? double.infinity : 0, minHeight),
            padding: pad,
          ),
          child: content,
        );
      case GpButtonVariant.outline:
        btn = OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(fullWidth ? double.infinity : 0, minHeight),
            padding: pad,
          ),
          child: content,
        );
      case GpButtonVariant.danger:
        btn = ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: GpColors.danger,
            foregroundColor: Colors.white,
            minimumSize: Size(fullWidth ? double.infinity : 0, minHeight),
            padding: pad,
          ),
          child: content,
        );
      case GpButtonVariant.ghost:
        btn = TextButton(
          onPressed: effectiveOnPressed,
          style: TextButton.styleFrom(
            foregroundColor: context.gpForeground,
            minimumSize: Size(fullWidth ? double.infinity : 0, minHeight),
            padding: pad,
          ),
          child: content,
        );
    }
    return btn;
  }
}
