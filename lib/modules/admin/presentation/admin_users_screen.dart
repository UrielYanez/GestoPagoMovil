import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/admin_api.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _correoFilterCtrl = TextEditingController();
  List<UsuarioModel> _users = [];
  int _page = 0;
  int _totalPages = 0;
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _correoFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final res = await context.read<AdminApi>().searchUsers(
            correo: _correoFilterCtrl.text,
            page: page,
            size: 15,
          );
      if (!mounted) return;
      setState(() {
        _users = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
      });
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      if (info.status == 404) {
        setState(() {
          _users = [];
          _totalPages = 0;
        });
      } else {
        setState(() {
          _errorMsg = info.message;
          _users = [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateAdminDialog() async {
    final correoCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String rol = 'ADMIN';
    String? correoErr;
    String? passErr;
    bool submitting = false;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Row(
            children: [
              Icon(LucideIcons.shieldPlus, color: GpColors.accent, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Crear usuario / administrador')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: correoCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico *',
                    errorText: correoErr,
                  ),
                ),
                const SizedBox(height: 10),
                GpPasswordField(
                  controller: passCtrl,
                  label: 'Contraseña *',
                  errorText: passErr,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: rol,
                  decoration: const InputDecoration(labelText: 'Rol *'),
                  items: GpValidators.rolOptions
                      .map(
                        (o) => DropdownMenuItem(value: o.id, child: Text(o.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => rol = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
            ),
            GpButton(
              label: 'Crear',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                final cErr = GpValidators.validateEmail(correoCtrl.text);
                final pErr = GpValidators.validatePassword(passCtrl.text);
                setModalState(() {
                  correoErr = cErr;
                  passErr = pErr;
                });
                if (cErr != null || pErr != null) return;
                setModalState(() => submitting = true);
                try {
                  await context.read<AdminApi>().createAdminUser(
                        correo: correoCtrl.text,
                        password: passCtrl.text,
                        rol: rol,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  setModalState(() => submitting = false);
                  if (ctx.mounted) {
                    GpToast.danger(
                      ctx,
                      'Error al crear usuario',
                      detail: extractApiError(e).message,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    correoCtrl.dispose();
    passCtrl.dispose();
    if (created == true && mounted) {
      GpToast.success(context, 'Usuario creado correctamente');
      await _load(0);
    }
  }

  Future<void> _openEditUserDialog(UsuarioModel user) async {
    final currentEmail = context.read<AuthProvider>().session?.correo;
    final isSelf = currentEmail == user.correo;
    String rol = user.rol;
    bool activo = user.activo;
    bool desbloquear = user.bloqueado;
    bool forzarCierre = false;
    final passCtrl = TextEditingController();
    String? passErr;
    bool submitting = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Row(
            children: [
              const Icon(LucideIcons.userCog, color: GpColors.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  user.correo,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelf) ...[
                  const GpAlert(
                    message:
                        'Estás editando tu propia cuenta administrativa activa.',
                    type: GpAlertType.warning,
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<String>(
                  initialValue: rol,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: GpValidators.rolOptions
                      .map(
                        (o) => DropdownMenuItem(value: o.id, child: Text(o.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => rol = v);
                  },
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usuario activo'),
                  value: activo,
                  onChanged: isSelf
                      ? null
                      : (v) => setModalState(() => activo = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Desbloquear acceso'),
                  subtitle: Text(
                    user.bloqueado
                        ? 'Bloqueado por intentos fallidos'
                        : 'Sin bloqueo activo',
                  ),
                  value: desbloquear,
                  onChanged: (v) => setModalState(() => desbloquear = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Forzar cierre de sesión (WEB/MÓVIL)'),
                  value: forzarCierre,
                  onChanged: (v) => setModalState(() => forzarCierre = v),
                ),
                const SizedBox(height: 6),
                GpPasswordField(
                  controller: passCtrl,
                  label: 'Nueva contraseña (opcional)',
                  errorText: passErr,
                ),
              ],
            ),
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
            ),
            GpButton(
              label: 'Guardar',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                String? pErr;
                if (passCtrl.text.trim().isNotEmpty) {
                  pErr = GpValidators.validatePassword(passCtrl.text);
                }
                setModalState(() => passErr = pErr);
                if (pErr != null) return;
                setModalState(() => submitting = true);
                try {
                  await context.read<AdminApi>().updateUser(
                        id: user.id,
                        rol: rol,
                        activo: activo,
                        desbloquear: desbloquear,
                        forzarCierreSesion: forzarCierre,
                        nuevaPassword: passCtrl.text,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  setModalState(() => submitting = false);
                  if (ctx.mounted) {
                    GpToast.danger(
                      ctx,
                      'Error al actualizar usuario',
                      detail: extractApiError(e).message,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    if (updated == true && mounted) {
      GpToast.success(context, 'Usuario actualizado');
      await _load(_page);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _load(_page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(LucideIcons.userCog, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Usuarios, Roles y Seguridad',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Crea administradores, desbloquea accesos, fuerza cierre de sesiones y actualiza roles.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GpButton(
                label: 'Crear usuario / admin',
                compact: true,
                icon: LucideIcons.shieldPlus,
                onPressed: _openCreateAdminDialog,
              ),
              GpButton(
                label: 'Ver clientes',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.users,
                onPressed: () => context.go('/admin/clientes'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _correoFilterCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Buscar por correo',
                      hintText: 'usuario@gestopago.com',
                      prefixIcon: Icon(LucideIcons.search, size: 18),
                    ),
                    onSubmitted: (_) => _load(0),
                  ),
                ),
                const SizedBox(width: 8),
                GpButton(
                  label: 'Buscar',
                  compact: true,
                  onPressed: () => _load(0),
                ),
              ],
            ),
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            GpAlert(message: _errorMsg!, type: GpAlertType.warning),
          ],
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando usuarios...'),
            )
          else if (_users.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.users,
              title: 'Sin usuarios',
              description: 'No se encontraron cuentas de usuario.',
            )
          else ...[
            for (final u in _users) ...[
              GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.correo,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpForeground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'ID ${u.id}${u.clienteId != null ? ' · Cliente #${u.clienteId}' : ''} · ${GpFormatters.accountTypeLabel(u.rol)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.gpMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GpStatusBadge(
                          status: u.bloqueado
                              ? 'BLOQUEADA'
                              : (u.activo ? 'ACTIVO' : 'INACTIVO'),
                        ),
                      ],
                    ),
                    if (u.fechaCreacion != null && u.fechaCreacion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Alta: ${GpFormatters.dateTime(u.fechaCreacion)}',
                          style: TextStyle(fontSize: 11.5, color: context.gpMuted),
                        ),
                      ),
                    const SizedBox(height: 10),
                    GpButton(
                      label: 'Gestionar acceso / rol',
                      variant: GpButtonVariant.outline,
                      compact: true,
                      fullWidth: true,
                      icon: LucideIcons.pencil,
                      onPressed: () => _openEditUserDialog(u),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_totalPages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GpButton(
                    label: 'Anterior',
                    variant: GpButtonVariant.outline,
                    compact: true,
                    onPressed: _page > 0 ? () => _load(_page - 1) : null,
                  ),
                  Text(
                    'Página ${_page + 1} de $_totalPages',
                    style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                  ),
                  GpButton(
                    label: 'Siguiente',
                    variant: GpButtonVariant.outline,
                    compact: true,
                    onPressed:
                        _page + 1 < _totalPages ? () => _load(_page + 1) : null,
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
