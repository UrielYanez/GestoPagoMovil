import 'package:flutter/material.dart';
import '../../core/theme/gp_colors.dart';

class GpStatusBadge extends StatelessWidget {
  final String status;
  final String? customLabel;

  const GpStatusBadge({
    super.key,
    required this.status,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final style = _resolve(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.border),
      ),
      child: Text(
        customLabel ?? style.label,
        style: TextStyle(
          color: style.fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  _BadgeStyle _resolve(String raw) {
    switch (raw.toUpperCase()) {
      case 'EXITOSA':
      case 'ACTIVA':
      case 'ACTIVO':
        return _BadgeStyle(
          label: raw.toUpperCase(),
          bg: GpColors.success.withValues(alpha: 0.14),
          fg: const Color(0xFF059669),
          border: GpColors.success.withValues(alpha: 0.4),
        );
      case 'RECHAZADA':
      case 'BLOQUEADA':
      case 'INACTIVA':
      case 'INACTIVO':
        return _BadgeStyle(
          label: raw.toUpperCase(),
          bg: GpColors.danger.withValues(alpha: 0.14),
          fg: GpColors.danger,
          border: GpColors.danger.withValues(alpha: 0.4),
        );
      case 'PENDIENTE_CONCILIACION':
      case 'EN_PROCESO':
        return _BadgeStyle(
          label: raw == 'PENDIENTE_CONCILIACION' ? 'PENDIENTE' : raw,
          bg: GpColors.warning.withValues(alpha: 0.16),
          fg: const Color(0xFFD97706),
          border: GpColors.warning.withValues(alpha: 0.4),
        );
      case 'GIFTCARD':
      case 'COMPRA_PIN':
        return _BadgeStyle(
          label: 'GIFT CARD',
          bg: GpColors.accent.withValues(alpha: 0.22),
          fg: const Color(0xFFB45309),
          border: GpColors.accent.withValues(alpha: 0.5),
        );
      case 'PAGO_SERVICIO':
        return _BadgeStyle(
          label: 'SERVICIO',
          bg: GpColors.info.withValues(alpha: 0.14),
          fg: GpColors.info,
          border: GpColors.info.withValues(alpha: 0.4),
        );
      case 'RECARGA':
        return _BadgeStyle(
          label: 'RECARGA',
          bg: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
          fg: const Color(0xFF7C3AED),
          border: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
        );
      default:
        return _BadgeStyle(
          label: raw,
          bg: Colors.grey.withValues(alpha: 0.14),
          fg: Colors.grey.shade700,
          border: Colors.grey.withValues(alpha: 0.35),
        );
    }
  }
}

class _BadgeStyle {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  const _BadgeStyle({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
  });
}
