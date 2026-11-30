import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';

class GpOtpInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final String? errorText;

  const GpOtpInput({
    super.key,
    required this.controller,
    this.onChanged,
    this.onCompleted,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final fieldBg = isDark ? GpColors.darkFieldBg : GpColors.lightSurface;
    final defaultTheme = PinTheme(
      width: 46,
      height: 52,
      textStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: context.gpForeground,
      ),
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: errorText != null ? GpColors.danger : context.gpBorder,
        ),
      ),
    );

    final focusedTheme = defaultTheme.copyDecorationWith(
      border: Border.all(color: GpColors.accent, width: 2),
      boxShadow: [
        BoxShadow(
          color: GpColors.accent.withValues(alpha: 0.25),
          blurRadius: 8,
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pinput(
          length: 6,
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          defaultPinTheme: defaultTheme,
          focusedPinTheme: focusedTheme,
          submittedPinTheme: defaultTheme,
          onChanged: onChanged,
          onCompleted: onCompleted,
        ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            errorText!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GpColors.danger, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
