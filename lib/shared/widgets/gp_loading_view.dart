import 'package:flutter/material.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';

class GpLoadingView extends StatelessWidget {
  final String message;
  const GpLoadingView({super.key, this.message = 'Cargando...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: GpColors.accent),
          const SizedBox(height: 14),
          Text(
            message,
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
        ],
      ),
    );
  }
}
