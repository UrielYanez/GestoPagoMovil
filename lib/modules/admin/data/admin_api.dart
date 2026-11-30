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
    bool? activo,
    int page = 0,
    int size = 15,
  }) async {
    final res = await _client.post(
      '/usuarios/buscar',
      data: {
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        'clienteId': ?clienteId,
        'activo': ?activo,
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
    String? rol,
    bool? activo,
    bool? desbloquear,
    bool? forzarCierreSesion,
    String? nuevaPassword,
  }) async {
    final res = await _client.patch(
      '/admin/usuarios/actualizar',
      data: {
        'id': id,
        'rol': ?rol,
        'activo': ?activo,
        'desbloquear': ?desbloquear,
        'forzarCierreSesion': ?forzarCierreSesion,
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
    String? correo,
    String? curp,
    int page = 0,
    int size = 12,
  }) async {
    final res = await _client.post(
      '/clientes/buscar',
      data: {
        if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
        if (curp != null && curp.trim().isNotEmpty) 'curp': curp.trim().toUpperCase(),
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

  Future<PaginatedResponse<CuentaModel>> searchAccounts({
    String? numeroCuenta,
    int? clienteId,
    String? estatus,
    int page = 0,
    int size = 15,
  }) async {
    final res = await _client.post(
      '/cuentas/buscar',
      data: {
        if (numeroCuenta != null && numeroCuenta.trim().isNotEmpty)
          'numeroCuenta': numeroCuenta.trim(),
        'clienteId': ?clienteId,
        if (estatus != null && estatus.isNotEmpty) 'estatus': estatus,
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

  Future<PaginatedResponse<ComprobantePagoModel>> searchTransactions({
    String? correo,
    String? numeroCuenta,
    String? upc,
    String? estado,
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
        if (estado != null && estado.isNotEmpty && estado != 'TODOS')
          'estado': estado,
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
