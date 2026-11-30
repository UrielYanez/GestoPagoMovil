import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';

enum GpAlertType { info, success, warning, danger }

class GpAlert extends StatelessWidget {
  final String? title;
  final String message;
  final GpAlertType type;
  final Widget? trailing;

  const GpAlert({
    super.key,
    this.title,
    required this.message,
    this.type = GpAlertType.info,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      GpAlertType.info => GpColors.info,
      GpAlertType.success => GpColors.success,
      GpAlertType.warning => GpColors.warning,
      GpAlertType.danger => GpColors.danger,
    };
    final icon = switch (type) {
      GpAlertType.info => LucideIcons.info,
      GpAlertType.success => LucideIcons.circleCheck,
      GpAlertType.warning => LucideIcons.triangleAlert,
      GpAlertType.danger => LucideIcons.shieldAlert,
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null && title!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.gpForeground,
                      ),
                    ),
                  ),
                Text(
                  message,
                  style: TextStyle(fontSize: 12, color: context.gpMuted),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
