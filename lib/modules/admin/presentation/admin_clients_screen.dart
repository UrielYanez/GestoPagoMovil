import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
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
import '../../../shared/widgets/gp_confirm_dialog.dart';
import '../../../shared/widgets/gp_cp_address_selector.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/admin_api.dart';

class AdminClientsScreen extends StatefulWidget {
  const AdminClientsScreen({super.key});

  @override
  State<AdminClientsScreen> createState() => _AdminClientsScreenState();
}

class _AdminClientsScreenState extends State<AdminClientsScreen> {
  final _nombreFilterCtrl = TextEditingController();
  final _apellidoFilterCtrl = TextEditingController();
  final _correoFilterCtrl = TextEditingController();
  final _curpFilterCtrl = TextEditingController();
  final _rfcFilterCtrl = TextEditingController();
  final _cuentaFilterCtrl = TextEditingController();
  String _activoFiltro = 'TODOS';
  bool _showFilters = false;

  List<ClienteModel> _clients = [];
  int _page = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _nombreFilterCtrl.dispose();
    _apellidoFilterCtrl.dispose();
    _correoFilterCtrl.dispose();
    _curpFilterCtrl.dispose();
    _rfcFilterCtrl.dispose();
    _cuentaFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final res = await context.read<AdminApi>().searchClients(
            nombre: _nombreFilterCtrl.text,
            apellidoPaterno: _apellidoFilterCtrl.text,
            correo: _correoFilterCtrl.text,
            curp: _curpFilterCtrl.text,
            rfc: _rfcFilterCtrl.text,
            numeroCuenta: _cuentaFilterCtrl.text,
            activo: _activoFiltro == 'TODOS' ? null : _activoFiltro == 'TRUE',
            page: page,
            size: 12,
          );
      if (!mounted) return;
      setState(() {
        _clients = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
        _totalElements = res.totalElementos;
      });
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      if (info.status == 404) {
        setState(() {
          _clients = [];
          _totalPages = 0;
          _totalElements = 0;
        });
      } else {
        setState(() {
          _errorMsg = info.message;
          _clients = [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deactivateClient(ClienteModel client) async {
    final fullName = '${client.nombre} ${client.apellidoPaterno}'.trim();
    final confirmed = await showGpConfirmDialog(
      context: context,
      title: 'Desactivar cliente',
      description:
          'Se desactivará la cuenta operativa de $fullName (${client.correoElectronico}). Podrá reactivarse posteriormente.',
      confirmLabel: 'Desactivar',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AdminApi>().deactivateClient(client.id);
      if (!mounted) return;
      GpToast.success(context, 'Cliente desactivado');
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'No se pudo desactivar',
          detail: extractApiError(e).message,
        );
      }
    }
  }

  Future<void> _reactivateClient(ClienteModel client) async {
    final fullName = '${client.nombre} ${client.apellidoPaterno}'.trim();
    final confirmed = await showGpConfirmDialog(
      context: context,
      title: 'Reactivar cliente',
      description:
          'Se reactivará el expediente de $fullName (${client.correoElectronico}), su acceso y su cuenta principal.',
      confirmLabel: 'Reactivar',
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AdminApi>().reactivateClient(client.id);
      if (!mounted) return;
      GpToast.success(context, 'Cliente reactivado');
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'No se pudo reactivar',
          detail: extractApiError(e).message,
        );
      }
    }
  }

  Future<void> _openDetailSheet(ClienteModel client) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _ClientDetailSheet(
        client: client,
        onAccountCreated: () => _load(_page),
      ),
    );
  }

  Future<void> _openEditModal(ClienteModel client) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditClientSheet(client: client),
    );
    if (saved == true && mounted) {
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
              const Icon(LucideIcons.users, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Administración de Clientes ($_totalElements)',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Filtros avanzados',
                icon: Icon(
                  LucideIcons.slidersHorizontal,
                  color: _showFilters ? GpColors.accent : context.gpMuted,
                ),
                onPressed: () => setState(() => _showFilters = !_showFilters),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Consulta ficha detallada, abre cuentas, edita datos, desactiva o reactiva clientes.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              children: [
                TextField(
                  controller: _correoFilterCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por correo electrónico',
                    hintText: 'cliente@correo.com',
                    prefixIcon: Icon(LucideIcons.search, size: 18),
                  ),
                  onSubmitted: (_) => _load(0),
                ),
                if (_showFilters) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nombreFilterCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Nombre'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _apellidoFilterCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Apellido pat.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _curpFilterCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(labelText: 'CURP'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _rfcFilterCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(labelText: 'RFC'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _cuentaFilterCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'No. cuenta'),
                        ),
                      ),
                      const SizedBox(width: 8),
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
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GpButton(
                        label: 'Buscar',
                        compact: true,
                        icon: LucideIcons.search,
                        onPressed: () => _load(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GpButton(
                      label: 'Limpiar',
                      variant: GpButtonVariant.outline,
                      compact: true,
                      onPressed: () {
                        _nombreFilterCtrl.clear();
                        _apellidoFilterCtrl.clear();
                        _correoFilterCtrl.clear();
                        _curpFilterCtrl.clear();
                        _rfcFilterCtrl.clear();
                        _cuentaFilterCtrl.clear();
                        setState(() => _activoFiltro = 'TODOS');
                        _load(0);
                      },
                    ),
                  ],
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
              child: GpLoadingView(message: 'Buscando clientes...'),
            )
          else if (_clients.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.users,
              title: 'Sin clientes',
              description: 'No se encontraron expedientes con esos filtros.',
            )
          else ...[
            for (final c in _clients) ...[
              GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  c.nombre,
                                  if (c.segundoNombre != null &&
                                      c.segundoNombre!.isNotEmpty)
                                    c.segundoNombre!,
                                  c.apellidoPaterno,
                                  c.apellidoMaterno,
                                ].join(' '),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpForeground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${c.correoElectronico} · ID ${c.id} · ${c.cuentas.length} cuenta(s)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.gpMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GpStatusBadge(
                          status: c.activo ? 'ACTIVO' : 'INACTIVO',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'CURP: ${c.curp} · RFC: ${c.rfc}',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.gpMuted,
                        fontFamily: 'monospace',
                      ),
                    ),
                    Text(
                      'Tel: ${c.telefonoMovil} · ${c.municipio}, ${c.estado}',
                      style: TextStyle(fontSize: 12, color: context.gpMuted),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GpButton(
                          label: 'Ficha / Cuentas',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.eye,
                          onPressed: () => _openDetailSheet(c),
                        ),
                        GpButton(
                          label: 'Editar',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.pencil,
                          onPressed: () => _openEditModal(c),
                        ),
                        if (c.activo)
                          GpButton(
                            label: 'Desactivar',
                            variant: GpButtonVariant.danger,
                            compact: true,
                            icon: LucideIcons.shieldOff,
                            onPressed: () => _deactivateClient(c),
                          )
                        else
                          GpButton(
                            label: 'Reactivar',
                            compact: true,
                            icon: LucideIcons.rotateCcw,
                            onPressed: () => _reactivateClient(c),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_totalPages > 1) _buildPagination(),
          ],
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return Row(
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
          onPressed: _page + 1 < _totalPages ? () => _load(_page + 1) : null,
        ),
      ],
    );
  }
}

class _ClientDetailSheet extends StatefulWidget {
  final ClienteModel client;
  final VoidCallback onAccountCreated;
  const _ClientDetailSheet({
    required this.client,
    required this.onAccountCreated,
  });

  @override
  State<_ClientDetailSheet> createState() => _ClientDetailSheetState();
}

class _ClientDetailSheetState extends State<_ClientDetailSheet> {
  bool _creatingAcc = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Cliente #${c.id}: ${c.nombre} ${c.apellidoPaterno}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
              GpStatusBadge(status: c.activo ? 'ACTIVO' : 'INACTIVO'),
            ],
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Correo: ${c.correoElectronico}\nMóvil: ${c.telefonoMovil}${c.telefonoAlternativo?.isNotEmpty == true ? ' · Alt: ${c.telefonoAlternativo}' : ''}',
                  style: TextStyle(fontSize: 12.5, color: context.gpForeground),
                ),
                const SizedBox(height: 6),
                Text(
                  'CURP: ${c.curp}\nRFC: ${c.rfc} · Nac: ${c.fechaNacimiento}',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    color: context.gpMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Laboral: ${c.ocupacion} en ${c.empresa} (${GpValidators.formatIngresoMensualRange(c.ingresoMensual)})',
                  style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                ),
                const SizedBox(height: 6),
                Text(
                  'Domicilio: ${c.calle} #${c.numeroExterior}${c.numeroInterior?.isNotEmpty == true ? ' Int. ${c.numeroInterior}' : ''}, Col. ${c.colonia}, CP ${c.codigoPostal}, ${c.municipio}, ${c.estado}.',
                  style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Cuentas (${c.cuentas.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: context.gpForeground,
                ),
              ),
              if (c.activo)
                GpButton(
                  label: 'Abrir cuenta',
                  compact: true,
                  icon: LucideIcons.plus,
                  isLoading: _creatingAcc,
                  onPressed: () async {
                    setState(() => _creatingAcc = true);
                    try {
                      final acc = await context
                          .read<AdminApi>()
                          .createAccountForClient(c.id);
                      if (!context.mounted) return;
                      GpToast.success(context, 'Cuenta creada',
                          detail: acc.numeroCuenta);
                      widget.onAccountCreated();
                      Navigator.of(context).pop();
                    } catch (e) {
                      if (context.mounted) {
                        GpToast.danger(context, 'Error al crear cuenta',
                            detail: extractApiError(e).message);
                      }
                    } finally {
                      if (mounted) setState(() => _creatingAcc = false);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (c.cuentas.isEmpty)
            Text(
              'Este cliente aún no tiene cuentas bancarias.',
              style: TextStyle(fontSize: 12.5, color: context.gpMuted),
            )
          else
            for (final acc in c.cuentas) ...[
              GpCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acc.numeroCuenta,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          GpFormatters.currency(acc.saldo),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    GpStatusBadge(status: acc.estatus),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _EditClientSheet extends StatefulWidget {
  final ClienteModel client;
  const _EditClientSheet({required this.client});

  @override
  State<_EditClientSheet> createState() => _EditClientSheetState();
}

class _EditClientSheetState extends State<_EditClientSheet> {
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _segundoCtrl;
  late final TextEditingController _patCtrl;
  late final TextEditingController _matCtrl;
  late final TextEditingController _correoCtrl;
  late final TextEditingController _telMovilCtrl;
  late final TextEditingController _telAltCtrl;
  String _ocupacion = '';
  late final TextEditingController _empresaCtrl;
  String _ingresoMensualId = '';
  late final TextEditingController _calleCtrl;
  late final TextEditingController _numExtCtrl;
  late final TextEditingController _numIntCtrl;
  late final TextEditingController _cpCtrl;
  late final TextEditingController _coloniaCtrl;
  late final TextEditingController _municipioCtrl;
  late final TextEditingController _estadoCtrl;
  Map<String, String> _errors = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _nombreCtrl = TextEditingController(text: c.nombre);
    _segundoCtrl = TextEditingController(text: c.segundoNombre ?? '');
    _patCtrl = TextEditingController(text: c.apellidoPaterno);
    _matCtrl = TextEditingController(text: c.apellidoMaterno);
    _correoCtrl = TextEditingController(text: c.correoElectronico);
    _telMovilCtrl = TextEditingController(text: c.telefonoMovil);
    _telAltCtrl = TextEditingController(text: c.telefonoAlternativo ?? '');
    _ocupacion = c.ocupacion;
    _empresaCtrl = TextEditingController(text: c.empresa);
    _ingresoMensualId = GpValidators.resolveIngresoMensualId(c.ingresoMensual);
    _calleCtrl = TextEditingController(text: c.calle);
    _numExtCtrl = TextEditingController(text: c.numeroExterior);
    _numIntCtrl = TextEditingController(text: c.numeroInterior ?? '');
    _cpCtrl = TextEditingController(text: c.codigoPostal);
    _coloniaCtrl = TextEditingController(text: c.colonia);
    _municipioCtrl = TextEditingController(text: c.municipio);
    _estadoCtrl = TextEditingController(text: c.estado);
  }

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl,
      _segundoCtrl,
      _patCtrl,
      _matCtrl,
      _correoCtrl,
      _telMovilCtrl,
      _telAltCtrl,
      _empresaCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
      _cpCtrl,
      _coloniaCtrl,
      _municipioCtrl,
      _estadoCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final errs = <String, String>{};
    void assign(String k, String? msg) {
      if (msg != null) errs[k] = msg;
    }

    assign('nombre', GpValidators.validateRequiredName(_nombreCtrl.text, 'El nombre'));
    assign(
      'segundoNombre',
      GpValidators.validateOptionalName(_segundoCtrl.text, 'El segundo nombre'),
    );
    assign(
      'apellidoPaterno',
      GpValidators.validateRequiredName(_patCtrl.text, 'El apellido paterno'),
    );
    assign(
      'apellidoMaterno',
      GpValidators.validateRequiredName(_matCtrl.text, 'El apellido materno'),
    );
    assign('correoElectronico', GpValidators.validateEmail(_correoCtrl.text));
    assign(
      'telefonoMovil',
      GpValidators.validatePhone10(_telMovilCtrl.text, required: true),
    );
    assign(
      'telefonoAlternativo',
      GpValidators.validatePhone10(_telAltCtrl.text, required: false),
    );
    assign(
      'ocupacion',
      GpValidators.validateRequiredText(_ocupacion, 'La ocupación'),
    );
    assign(
      'empresa',
      GpValidators.validateRequiredText(_empresaCtrl.text, 'La empresa', minLength: 2),
    );
    assign(
      'ingresoMensual',
      GpValidators.validatePositiveNumber(
        _ingresoMensualId,
        'El rango de ingreso mensual',
      ),
    );
    assign(
      'calle',
      GpValidators.validateRequiredText(_calleCtrl.text, 'La calle', minLength: 3),
    );
    assign(
      'numeroExterior',
      GpValidators.validateRequiredText(
        _numExtCtrl.text,
        'El número exterior',
      ),
    );
    assign('codigoPostal', GpValidators.validateCodigoPostal(_cpCtrl.text));
    assign(
      'colonia',
      GpValidators.validateRequiredText(_coloniaCtrl.text, 'La colonia'),
    );
    assign(
      'municipio',
      GpValidators.validateRequiredText(_municipioCtrl.text, 'El municipio'),
    );
    assign(
      'estado',
      GpValidators.validateRequiredText(_estadoCtrl.text, 'El estado'),
    );

    setState(() => _errors = errs);
    if (errs.isNotEmpty) {
      GpToast.warning(
        context,
        'Corrige los campos marcados',
        detail: errs.values.first,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = GpValidators.stripEmptyOptionals({
        'id': widget.client.id,
        'nombre': _nombreCtrl.text,
        'segundoNombre': _segundoCtrl.text,
        'apellidoPaterno': _patCtrl.text,
        'apellidoMaterno': _matCtrl.text,
        'correoElectronico': _correoCtrl.text,
        'telefonoMovil': _telMovilCtrl.text,
        'telefonoAlternativo': _telAltCtrl.text,
        'ocupacion': _ocupacion,
        'empresa': _empresaCtrl.text,
        'ingresoMensual': GpValidators.parseFormattedNumber(_ingresoMensualId),
        'calle': _calleCtrl.text,
        'numeroExterior': _numExtCtrl.text,
        'numeroInterior': _numIntCtrl.text,
        'codigoPostal': _cpCtrl.text,
        'colonia': _coloniaCtrl.text,
        'municipio': _municipioCtrl.text,
        'estado': _estadoCtrl.text,
      });
      await context.read<AdminApi>().updateClient(payload);
      if (!mounted) return;
      GpToast.success(context, 'Cliente actualizado');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'Error al guardar cliente',
          detail: extractApiError(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          children: [
            Text(
              'Editar cliente #${widget.client.id}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.gpForeground,
              ),
            ),
            const SizedBox(height: 12),
            _field(_nombreCtrl, 'Nombre *', _errors['nombre']),
            const SizedBox(height: 10),
            _field(_segundoCtrl, 'Segundo nombre', _errors['segundoNombre']),
            const SizedBox(height: 10),
            _field(_patCtrl, 'Apellido paterno *', _errors['apellidoPaterno']),
            const SizedBox(height: 10),
            _field(_matCtrl, 'Apellido materno *', _errors['apellidoMaterno']),
            const SizedBox(height: 10),
            _field(
              _correoCtrl,
              'Correo electrónico *',
              _errors['correoElectronico'],
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 10),
            _field(
              _telMovilCtrl,
              'Teléfono móvil (10 dígitos) *',
              _errors['telefonoMovil'],
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            _field(
              _telAltCtrl,
              'Teléfono alternativo',
              _errors['telefonoAlternativo'],
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _ocupacion.isEmpty ? null : _ocupacion,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Ocupación *',
                errorText: _errors['ocupacion'],
              ),
              items: (_ocupacion.isNotEmpty &&
                      !GpValidators.ocupacionOptions
                          .any((o) => o.id == _ocupacion)
                  ? [
                      SelectOption(_ocupacion, _ocupacion),
                      ...GpValidators.ocupacionOptions,
                    ]
                  : GpValidators.ocupacionOptions)
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.id,
                      child: Text(o.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _ocupacion = v ?? ''),
            ),
            const SizedBox(height: 10),
            _field(_empresaCtrl, 'Empresa *', _errors['empresa']),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue:
                  _ingresoMensualId.isEmpty ? null : _ingresoMensualId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Ingreso mensual (MXN) *',
                errorText: _errors['ingresoMensual'],
              ),
              items: GpValidators.ingresoMensualOptions
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.id,
                      child: Text(o.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _ingresoMensualId = v ?? ''),
            ),
            const SizedBox(height: 10),
            _field(_calleCtrl, 'Calle *', _errors['calle']),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _field(
                    _numExtCtrl,
                    'No. Exterior *',
                    _errors['numeroExterior'],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(_numIntCtrl, 'No. Interior', null),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GpCpAddressSelector(
              cpController: _cpCtrl,
              coloniaController: _coloniaCtrl,
              municipioController: _municipioCtrl,
              estadoController: _estadoCtrl,
              cpError: _errors['codigoPostal'],
              coloniaError: _errors['colonia'],
              municipioError: _errors['municipio'],
              estadoError: _errors['estado'],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GpButton(
                    label: 'Cancelar',
                    variant: GpButtonVariant.outline,
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GpButton(
                    label: 'Guardar cambios',
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    String? error, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
      ),
    );
  }
}
