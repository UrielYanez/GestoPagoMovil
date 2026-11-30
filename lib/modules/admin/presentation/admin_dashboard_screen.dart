import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../data/admin_api.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminResumenModel? _resumen;
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final res = await context.read<AdminApi>().getSummary();
      if (!mounted) return;
      setState(() => _resumen = res);
    } catch (e) {
      if (mounted) setState(() => _errorMsg = extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _resumen == null) {
      return const GpLoadingView(message: 'Cargando métricas globales...');
    }

    final r = _resumen;
    final pctExito = (r != null && r.totalTransacciones > 0)
        ? (r.transaccionesExitosas / r.totalTransacciones).clamp(0.0, 1.0)
        : 0.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(LucideIcons.shield, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Panel de Administración Total',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Actualizar métricas',
                icon: const Icon(LucideIcons.refreshCw, size: 18),
                onPressed: _load,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Supervisión en tiempo real de sesiones, usuarios, clientes, cuentas, depósitos, catálogo y transacciones.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GpButton(
                label: 'Usuarios / Admins',
                compact: true,
                icon: LucideIcons.userCog,
                onPressed: () => context.go('/admin/usuarios'),
              ),
              GpButton(
                label: 'Productos',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.package,
                onPressed: () => context.go('/admin/productos'),
              ),
            ],
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 14),
            GpAlert(message: _errorMsg!, type: GpAlertType.danger),
          ],
          if (r != null) ...[
            if (!r.catalogoDisponible) ...[
              const SizedBox(height: 14),
              const GpAlert(
                title: 'Catálogo de productos sin respuesta',
                message:
                    'Las métricas de cuentas y transacciones están al día; el conteo de productos aparecerá cuando se restablezca la conexión con MongoDB.',
                type: GpAlertType.warning,
              ),
            ],
            const SizedBox(height: 14),
            GpCard(
              backgroundColor: GpColors.darkSurface,
              borderColor: GpColors.darkBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SALDO GLOBAL EN CUENTAS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: GpColors.darkMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    GpFormatters.currency(r.saldoGlobalCuentas),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: GpColors.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.totalCuentas} cuentas · Activas: ${r.cuentasActivas} · Bloq: ${r.cuentasBloqueadas} · Inact: ${r.cuentasInactivas}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: GpColors.darkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _kpiCard(
                    context,
                    title: 'Clientes',
                    value: '${r.totalClientes}',
                    subtitle:
                        'Activos: ${r.clientesActivos} · Inact: ${r.clientesInactivos}',
                    icon: LucideIcons.userCheck,
                    onTap: () => context.go('/admin/clientes'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _kpiCard(
                    context,
                    title: 'Usuarios y Sesiones',
                    value: '${r.totalUsuarios}',
                    subtitle:
                        'Admins: ${r.totalAdmins} · Bloq: ${r.usuariosBloqueados} · En vivo: ${r.sesionesActivas}',
                    icon: LucideIcons.users,
                    onTap: () => context.go('/admin/usuarios'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => context.go('/admin/transacciones'),
              borderRadius: BorderRadius.circular(16),
              child: GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TRANSACCIONES Y VOLUMEN EXITOSO',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: context.gpMuted,
                          ),
                        ),
                        const Icon(LucideIcons.receiptText,
                            size: 16, color: GpColors.accent),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      GpFormatters.currency(r.montoTotalTransaccionesExitosas),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.gpForeground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${r.totalTransacciones} ops · Éxito: ${r.transaccionesExitosas} (${(pctExito * 100).round()}%) · Rech: ${r.transaccionesRechazadas} · Pend: ${r.transaccionesPendientes}',
                      style: TextStyle(fontSize: 11.5, color: context.gpMuted),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pctExito,
                        minHeight: 6,
                        backgroundColor: context.gpSurfaceSecondary,
                        color: GpColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _kpiCard(
                    context,
                    title: 'Depósitos acumulados',
                    value: GpFormatters.currency(r.montoTotalDepositos),
                    subtitle: '${r.totalDepositos} abonos registrados',
                    icon: LucideIcons.arrowDownToLine,
                    onTap: () => context.go('/admin/cuentas'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _kpiCard(
                    context,
                    title: 'Catálogo',
                    value: r.catalogoDisponible ? '${r.totalProductos}' : 'N/D',
                    subtitle:
                        'Act: ${r.productosActivos} · Inact: ${r.productosInactivos}',
                    icon: LucideIcons.package,
                    onTap: () => context.go('/admin/productos'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Accesos rápidos',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GpButton(
                        label: 'Clientes',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        icon: LucideIcons.users,
                        onPressed: () => context.go('/admin/clientes'),
                      ),
                      GpButton(
                        label: 'Cuentas y Depósitos',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        icon: LucideIcons.wallet,
                        onPressed: () => context.go('/admin/cuentas'),
                      ),
                      GpButton(
                        label: 'Auditoría pagos',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        icon: LucideIcons.arrowLeftRight,
                        onPressed: () => context.go('/admin/transacciones'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kpiCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: GpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: context.gpMuted,
                    ),
                  ),
                ),
                Icon(icon, size: 16, color: GpColors.accent),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: context.gpForeground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: context.gpMuted),
            ),
          ],
        ),
      ),
    );
  }
}
