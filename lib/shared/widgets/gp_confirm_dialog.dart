import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';
import 'gp_button.dart';

Future<bool> showGpConfirmDialog({
  required BuildContext context,
  required String title,
  required String description,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool isDanger = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          Icon(
            isDanger ? LucideIcons.shieldAlert : LucideIcons.triangleAlert,
            color: isDanger ? GpColors.danger : GpColors.warning,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ctx.gpForeground,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        description,
        style: TextStyle(fontSize: 13.5, color: ctx.gpMuted),
      ),
      actions: [
        GpButton(
          label: cancelLabel,
          variant: GpButtonVariant.outline,
          compact: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        GpButton(
          label: confirmLabel,
          variant: isDanger ? GpButtonVariant.danger : GpButtonVariant.primary,
          compact: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return res == true;
}
