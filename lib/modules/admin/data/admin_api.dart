import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class AdminApi {
  final ApiClient _client;
  AdminApi(this._client);

  Future<AdminResumenModel> getSummary() async {
    final res = await _client.post('/admin/resumen');
    final api = ApiResponse<AdminResumenModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => AdminResumenModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<CatProductModel> createProduct(Map<String, dynamic> payload) async {
    final res = await _client.post('/admin/productos', data: payload);
    final api = ApiResponse<CatProductModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CatProductModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<CatProductModel> updateProduct(Map<String, dynamic> payload) async {
    final res = await _client.patch('/admin/productos/actualizar', data: payload);
    final api = ApiResponse<CatProductModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CatProductModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<String> changeProductsStatus(
    List<String> idsProducto,
    String status,
  ) async {
    final res = await _client.patch(
      '/admin/productos/cambiar-estado',
      data: {'idsProducto': idsProducto, 'status': status},
    );
    final map = Map<String, dynamic>.from(res.data as Map);
    return map['mensaje']?.toString() ?? 'Estado actualizado.';
  }

  Future<void> deleteProduct(String idProducto) async {
    await _client.post(
      '/admin/productos/eliminar',
      data: {'idProducto': idProducto},
    );
  }

  Future<String> syncProducts() async {
    final res = await _client.post('/productos/sincronizar');
    final map = Map<String, dynamic>.from(res.data as Map);
    return map['mensaje']?.toString() ?? 'Sincronización completada.';
  }

  Future<PaginatedResponse<UsuarioModel>> searchUsers({
    String? correo,
    int? clienteId,
    String? rol,
    bool? activo,
    bool? bloqueado,
    bool? totpHabilitado,
    bool? sesionActiva,
    int page = 0,
    int size = 15,
  }) async {
    final res = await _client.post(
      '/usuarios/buscar',
      data: {
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        'clienteId': ?clienteId,
        if (rol != null && rol.isNotEmpty && rol != 'TODOS') 'rol': rol,
        'activo': ?activo,
        'bloqueado': ?bloqueado,
        'totpHabilitado': ?totpHabilitado,
        'sesionActiva': ?sesionActiva,
        'page': page,
        'size': size,
      },
    );
    final api = ApiResponse<PaginatedResponse<UsuarioModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        UsuarioModel.fromJson,
      ),
    );
    return api.datos ?? _emptyPage(size);
  }

  Future<UsuarioModel> createAdminUser({
    required String correo,
    required String password,
    required String rol,
    int? clienteId,
  }) async {
    final res = await _client.post(
      '/admin/usuarios/crear-admin',
      data: {
        'correo': correo.trim(),
        'password': password,
        'rol': rol,
        'clienteId': ?clienteId,
      },
    );
    final api = ApiResponse<UsuarioModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => UsuarioModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<UsuarioModel> updateUser({
    required int id,
    String? correo,
    String? rol,
    bool? activo,
    bool? desbloquear,
    bool? forzarCierreSesion,
    bool? resetear2fa,
    String? nuevaPassword,
  }) async {
    final res = await _client.patch(
      '/admin/usuarios/actualizar',
      data: {
        'id': id,
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        'rol': ?rol,
        'activo': ?activo,
        'desbloquear': ?desbloquear,
        'forzarCierreSesion': ?forzarCierreSesion,
        'resetear2fa': ?resetear2fa,
        if (nuevaPassword != null && nuevaPassword.trim().isNotEmpty)
          'nuevaPassword': nuevaPassword,
      },
    );
    final api = ApiResponse<UsuarioModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => UsuarioModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<PaginatedResponse<ClienteModel>> searchClients({
    String? nombre,
    String? apellidoPaterno,
    String? correo,
    String? curp,
    String? rfc,
    String? numeroCuenta,
    bool? activo,
    int page = 0,
    int size = 12,
  }) async {
    final res = await _client.post(
      '/clientes/buscar',
      data: {
        if (nombre != null && nombre.trim().isNotEmpty) 'nombre': nombre.trim(),
        if (apellidoPaterno != null && apellidoPaterno.trim().isNotEmpty)
          'apellidoPaterno': apellidoPaterno.trim(),
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        if (curp != null && curp.trim().isNotEmpty) 'curp': curp.trim().toUpperCase(),
        if (rfc != null && rfc.trim().isNotEmpty) 'rfc': rfc.trim().toUpperCase(),
        if (numeroCuenta != null && numeroCuenta.trim().isNotEmpty)
          'numeroCuenta': numeroCuenta.trim(),
        'activo': ?activo,
        'page': page,
        'size': size,
      },
    );
    final api = ApiResponse<PaginatedResponse<ClienteModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        ClienteModel.fromJson,
      ),
    );
    return api.datos ?? _emptyPage(size);
  }

  Future<ClienteModel> updateClient(Map<String, dynamic> payload) async {
    final res = await _client.patch('/clientes/actualizar', data: payload);
    final api = ApiResponse<ClienteModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ClienteModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<void> deactivateClient(int id) async {
    await _client.post('/clientes/desactivar', data: {'id': id});
  }

  Future<ClienteModel> reactivateClient(int id) async {
    final res = await _client.post('/admin/clientes/reactivar', data: {'id': id});
    final api = ApiResponse<ClienteModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ClienteModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<PaginatedResponse<CuentaModel>> searchAccounts({
    String? numeroCuenta,
    String? titular,
    int? clienteId,
    String? estatus,
    double? saldoMin,
    double? saldoMax,
    String? ordenarPor,
    int page = 0,
    int size = 15,
  }) async {
    final res = await _client.post(
      '/cuentas/buscar',
      data: {
        if (numeroCuenta != null && numeroCuenta.trim().isNotEmpty)
          'numeroCuenta': numeroCuenta.trim(),
        if (titular != null && titular.trim().isNotEmpty)
          'titular': titular.trim(),
        'clienteId': ?clienteId,
        if (estatus != null && estatus.isNotEmpty && estatus != 'TODOS')
          'estatus': estatus,
        'saldoMin': ?saldoMin,
        'saldoMax': ?saldoMax,
        if (ordenarPor != null && ordenarPor.isNotEmpty) 'ordenarPor': ordenarPor,
        'page': page,
        'size': size,
      },
    );
    final api = ApiResponse<PaginatedResponse<CuentaModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        CuentaModel.fromJson,
      ),
    );
    return api.datos ?? _emptyPage(size);
  }

  Future<CuentaModel> createAccountForClient(int clienteId) async {
    final res = await _client.post('/cuentas', data: {'clienteId': clienteId});
    final api = ApiResponse<CuentaModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CuentaModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<CuentaModel> depositToAccount({
    required String numeroCuenta,
    required double monto,
    String? concepto,
  }) async {
    final res = await _client.post(
      '/cuentas/depositar',
      data: {
        'numeroCuenta': numeroCuenta.trim(),
        'monto': monto,
        if (concepto != null && concepto.trim().isNotEmpty)
          'concepto': concepto.trim(),
      },
    );
    final api = ApiResponse<CuentaModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CuentaModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<CuentaModel> updateAccount({
    required String numeroCuenta,
    double? saldo,
    String? estatus,
  }) async {
    final res = await _client.patch(
      '/cuentas/actualizar',
      data: {
        'numeroCuenta': numeroCuenta.trim(),
        'saldo': ?saldo,
        if (estatus != null && estatus.isNotEmpty) 'estatus': estatus,
      },
    );
    final api = ApiResponse<CuentaModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CuentaModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<HistorialDepositosResponseModel> getGlobalDeposits(
    Map<String, dynamic> payload,
  ) async {
    final res =
        await _client.post('/cuentas/depositos/historial', data: payload);
    final api = ApiResponse<HistorialDepositosResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => HistorialDepositosResponseModel.fromJson(
        Map<String, dynamic>.from(raw as Map),
      ),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<PaginatedResponse<ComprobantePagoModel>> searchTransactions({
    String? correo,
    String? numeroCuenta,
    String? upc,
    String? busqueda,
    String? estado,
    double? montoMin,
    double? montoMax,
    String? fechaInicio,
    String? fechaFin,
    int page = 0,
    int size = 15,
  }) async {
    final res = await _client.post(
      '/admin/transacciones/buscar',
      data: {
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        if (numeroCuenta != null && numeroCuenta.trim().isNotEmpty)
          'numeroCuenta': numeroCuenta.trim(),
        if (upc != null && upc.trim().isNotEmpty) 'upc': upc.trim(),
        if (busqueda != null && busqueda.trim().isNotEmpty)
          'busqueda': busqueda.trim(),
        if (estado != null && estado.isNotEmpty && estado != 'TODOS')
          'estado': estado,
        'montoMin': ?montoMin,
        'montoMax': ?montoMax,
        if (fechaInicio != null && fechaInicio.trim().isNotEmpty)
          'fechaInicio': fechaInicio.trim(),
        if (fechaFin != null && fechaFin.trim().isNotEmpty)
          'fechaFin': fechaFin.trim(),
        'page': page,
        'size': size,
      },
    );
    final api = ApiResponse<PaginatedResponse<ComprobantePagoModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        ComprobantePagoModel.fromJson,
      ),
    );
    return api.datos ?? _emptyPage(size);
  }

  Future<ComprobantePagoModel> conciliateTransaction(String upc) async {
    final res = await _client.post('/pagos/conciliar', data: {'upc': upc});
    final api = ApiResponse<ComprobantePagoModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) =>
          ComprobantePagoModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  PaginatedResponse<T> _emptyPage<T>(int size) => PaginatedResponse<T>(
        contenido: const [],
        paginaActual: 0,
        tamanoPagina: size,
        totalElementos: 0,
        totalPaginas: 0,
        esPrimera: true,
        esUltima: true,
      );
}
