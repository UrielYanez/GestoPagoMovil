import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final _clienteIdCtrl = TextEditingController();
  String _rolFiltro = 'TODOS';
  String _activoFiltro = 'TODOS';
  String _bloqueadoFiltro = 'TODOS';
  String _totpFiltro = 'TODOS';
  String _sesionFiltro = 'TODOS';
  bool _showFilters = false;

  List<UsuarioModel> _users = [];
  int _page = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  bool _loading = true;
  bool _busyAction = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _correoFilterCtrl.dispose();
    _clienteIdCtrl.dispose();
    super.dispose();
  }

  bool? _parseTri(String val) => val == 'TODOS' ? null : val == 'TRUE';

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final cliId = int.tryParse(_clienteIdCtrl.text.trim());
      final res = await context.read<AdminApi>().searchUsers(
            correo: _correoFilterCtrl.text,
            clienteId: cliId,
            rol: _rolFiltro,
            activo: _parseTri(_activoFiltro),
            bloqueado: _parseTri(_bloqueadoFiltro),
            totpHabilitado: _parseTri(_totpFiltro),
            sesionActiva: _parseTri(_sesionFiltro),
            page: page,
            size: 15,
          );
      if (!mounted) return;
      setState(() {
        _users = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
        _totalElements = res.totalElementos;
      });
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      if (info.status == 404) {
        setState(() {
          _users = [];
          _totalPages = 0;
          _totalElements = 0;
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

  Future<void> _quickUpdate(
    UsuarioModel user, {
    bool? desbloquear,
    bool? forzarCierreSesion,
    bool? resetear2fa,
    required String okTitle,
  }) async {
    setState(() => _busyAction = true);
    try {
      await context.read<AdminApi>().updateUser(
            id: user.id,
            desbloquear: desbloquear,
            forzarCierreSesion: forzarCierreSesion,
            resetear2fa: resetear2fa,
          );
      if (!mounted) return;
      GpToast.success(context, okTitle, detail: user.correo);
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'No se pudo aplicar acción',
          detail: extractApiError(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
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
    final correoCtrl = TextEditingController(text: user.correo);
    String rol = user.rol;
    bool activo = user.activo;
    bool desbloquear = user.bloqueado;
    bool forzarCierre = false;
    bool resetear2fa = false;
    final passCtrl = TextEditingController();
    String? correoErr;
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
                TextField(
                  controller: correoCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico',
                    errorText: correoErr,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: rol,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: GpValidators.rolOptions
                      .map(
                        (o) => DropdownMenuItem(value: o.id, child: Text(o.label)),
                      )
                      .toList(),
                  onChanged: isSelf
                      ? null
                      : (v) {
                          if (v != null) setModalState(() => rol = v);
                        },
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usuario activo'),
                  value: activo,
                  onChanged:
                      isSelf ? null : (v) => setModalState(() => activo = v),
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Restablecer QR 2FA Authenticator'),
                  value: resetear2fa,
                  onChanged: (v) => setModalState(() => resetear2fa = v),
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
                final cErr = GpValidators.validateEmail(correoCtrl.text);
                String? pErr;
                if (passCtrl.text.trim().isNotEmpty) {
                  pErr = GpValidators.validatePassword(passCtrl.text);
                }
                setModalState(() {
                  correoErr = cErr;
                  passErr = pErr;
                });
                if (cErr != null || pErr != null) return;
                setModalState(() => submitting = true);
                try {
                  await context.read<AdminApi>().updateUser(
                        id: user.id,
                        correo: correoCtrl.text.trim() != user.correo
                            ? correoCtrl.text.trim()
                            : null,
                        rol: rol,
                        activo: activo,
                        desbloquear: desbloquear,
                        forzarCierreSesion: forzarCierre,
                        resetear2fa: resetear2fa,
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
    correoCtrl.dispose();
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
                  'Usuarios, Roles y Seguridad ($_totalElements)',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Supervisa sesiones activas (WEB/MÓVIL), desbloquea accesos y restablece Google Authenticator.',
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
                label: _showFilters ? 'Ocultar filtros' : 'Filtros avanzados',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.slidersHorizontal,
                onPressed: () => setState(() => _showFilters = !_showFilters),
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
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _correoFilterCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Buscar por correo',
                          hintText: '@gmail.com / @outlook.com',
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
                if (_showFilters) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _clienteIdCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration:
                              const InputDecoration(labelText: 'ID Cliente'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _rolFiltro,
                          decoration: const InputDecoration(labelText: 'Rol'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'ADMIN', child: Text('ADMIN')),
                            DropdownMenuItem(
                                value: 'CLIENTE', child: Text('CLIENTE')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _rolFiltro = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _activoFiltro,
                          decoration:
                              const InputDecoration(labelText: 'Estado'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'TRUE', child: Text('Activos')),
                            DropdownMenuItem(
                                value: 'FALSE', child: Text('Inactivos')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _activoFiltro = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _bloqueadoFiltro,
                          decoration:
                              const InputDecoration(labelText: 'Bloqueo'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'TRUE', child: Text('Bloqueados')),
                            DropdownMenuItem(
                                value: 'FALSE', child: Text('Sin bloqueo')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _bloqueadoFiltro = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _totpFiltro,
                          decoration: const InputDecoration(labelText: '2FA QR'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'TRUE', child: Text('2FA OK')),
                            DropdownMenuItem(
                                value: 'FALSE', child: Text('Pendiente')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _totpFiltro = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _sesionFiltro,
                          decoration:
                              const InputDecoration(labelText: 'Sesión'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todas')),
                            DropdownMenuItem(
                                value: 'TRUE', child: Text('En línea')),
                            DropdownMenuItem(
                                value: 'FALSE', child: Text('Sin sesión')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _sesionFiltro = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GpButton(
                          label: 'Aplicar filtros',
                          compact: true,
                          onPressed: () => _load(0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GpButton(
                        label: 'Limpiar',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        onPressed: () {
                          _correoFilterCtrl.clear();
                          _clienteIdCtrl.clear();
                          setState(() {
                            _rolFiltro = 'TODOS';
                            _activoFiltro = 'TODOS';
                            _bloqueadoFiltro = 'TODOS';
                            _totpFiltro = 'TODOS';
                            _sesionFiltro = 'TODOS';
                          });
                          _load(0);
                        },
                      ),
                    ],
                  ),
                ],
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
                                'ID ${u.id}${u.clienteId != null ? ' · Cliente #${u.clienteId}' : ''} · ${u.rol}',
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
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        GpStatusBadge(
                          status: u.totpHabilitado
                              ? 'ACTIVO'
                              : 'PENDIENTE_CONCILIACION',
                          customLabel: u.totpHabilitado
                              ? '2FA Vinculado'
                              : 'QR Pendiente',
                        ),
                        if (u.sesionActiva)
                          GpStatusBadge(
                            status: 'EXITOSA',
                            customLabel:
                                'En línea (${u.plataformaActiva ?? 'WEB'})',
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (u.bloqueado)
                          GpButton(
                            label: 'Desbloquear',
                            variant: GpButtonVariant.outline,
                            compact: true,
                            icon: LucideIcons.unlock,
                            isLoading: _busyAction,
                            onPressed: () => _quickUpdate(
                              u,
                              desbloquear: true,
                              okTitle: 'Usuario desbloqueado',
                            ),
                          ),
                        if (u.sesionActiva)
                          GpButton(
                            label: 'Cerrar sesión',
                            variant: GpButtonVariant.outline,
                            compact: true,
                            icon: LucideIcons.logOut,
                            isLoading: _busyAction,
                            onPressed: () => _quickUpdate(
                              u,
                              forzarCierreSesion: true,
                              okTitle: 'Sesión remota cerrada',
                            ),
                          ),
                        GpButton(
                          label: 'Reset QR 2FA',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.qrCode,
                          isLoading: _busyAction,
                          onPressed: () => _quickUpdate(
                            u,
                            resetear2fa: true,
                            okTitle: '2FA restablecido (pedirá nuevo QR)',
                          ),
                        ),
                        GpButton(
                          label: 'Editar',
                          compact: true,
                          icon: LucideIcons.pencil,
                          onPressed: () => _openEditUserDialog(u),
                        ),
                      ],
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
