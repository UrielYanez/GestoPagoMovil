import 'package:flutter/material.dart';
import '../../core/theme/gp_colors.dart';

class GpToast {
  GpToast._();

  static void success(BuildContext context, String title, {String? detail}) =>
      _show(context, title, detail, GpColors.success);

  static void danger(BuildContext context, String title, {String? detail}) =>
      _show(context, title, detail, GpColors.danger);

  static void warning(BuildContext context, String title, {String? detail}) =>
      _show(context, title, detail, GpColors.warning);

  static void info(BuildContext context, String title, {String? detail}) =>
      _show(context, title, detail, GpColors.info);

  static void _show(
    BuildContext context,
    String title,
    String? detail,
    Color accent,
  ) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: GpColors.accentForeground,
        content: Row(
          children: [
            Container(
              width: 4,
              height: detail != null ? 36 : 20,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  if (detail != null && detail.isNotEmpty)
                    Text(
                      detail,
                      style: const TextStyle(
                        color: Color(0xFFD9DADC),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
