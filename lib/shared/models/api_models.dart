class ApiResponse<T> {
  final bool exito;
  final String mensaje;
  final T? datos;
  final int codigoEstado;

  const ApiResponse({
    required this.exito,
    required this.mensaje,
    this.datos,
    required this.codigoEstado,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw)? fromData,
  ) {
    return ApiResponse<T>(
      exito: json['exito'] == true,
      mensaje: json['mensaje']?.toString() ?? '',
      datos: json['datos'] != null && fromData != null
          ? fromData(json['datos'])
          : json['datos'] as T?,
      codigoEstado: (json['codigoEstado'] as num?)?.toInt() ?? 200,
    );
  }
}

class PaginatedResponse<T> {
  final List<T> contenido;
  final int paginaActual;
  final int tamanoPagina;
  final int totalElementos;
  final int totalPaginas;
  final bool esPrimera;
  final bool esUltima;

  const PaginatedResponse({
    required this.contenido,
    required this.paginaActual,
    required this.tamanoPagina,
    required this.totalElementos,
    required this.totalPaginas,
    required this.esPrimera,
    required this.esUltima,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemFromJson,
  ) {
    final list = (json['contenido'] as List? ?? [])
        .whereType<Map>()
        .map((e) => itemFromJson(Map<String, dynamic>.from(e)))
        .toList();
    return PaginatedResponse<T>(
      contenido: list,
      paginaActual: (json['paginaActual'] as num?)?.toInt() ?? 0,
      tamanoPagina: (json['tamanoPagina'] as num?)?.toInt() ?? 10,
      totalElementos: (json['totalElementos'] as num?)?.toInt() ?? 0,
      totalPaginas: (json['totalPaginas'] as num?)?.toInt() ?? 0,
      esPrimera: json['esPrimera'] == true,
      esUltima: json['esUltima'] == true,
    );
  }
}

class LoginResponseModel {
  final String? token;
  final String correo;
  final int? expiraEn;
  final String? sessionId;
  final String? plataforma;
  final int? clienteId;
  final String? nombreCliente;
  final String? numeroCuentaPrincipal;
  final double? saldoDisponible;
  final bool requiere2fa;
  final String? challengeToken;
  final bool totpConfigurado;
  final String? otpAuthUri;
  final String? secretManual;
  final String rol;

  const LoginResponseModel({
    this.token,
    required this.correo,
    this.expiraEn,
    this.sessionId,
    this.plataforma,
    this.clienteId,
    this.nombreCliente,
    this.numeroCuentaPrincipal,
    this.saldoDisponible,
    this.requiere2fa = false,
    this.challengeToken,
    this.totpConfigurado = false,
    this.otpAuthUri,
    this.secretManual,
    this.rol = 'CLIENTE',
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    return LoginResponseModel(
      token: json['token']?.toString(),
      correo: json['correo']?.toString() ?? '',
      expiraEn: (json['expiraEn'] as num?)?.toInt(),
      sessionId: json['sessionId']?.toString(),
      plataforma: json['plataforma']?.toString(),
      clienteId: (json['clienteId'] as num?)?.toInt(),
      nombreCliente: json['nombreCliente']?.toString(),
      numeroCuentaPrincipal: json['numeroCuentaPrincipal']?.toString(),
      saldoDisponible: (json['saldoDisponible'] as num?)?.toDouble(),
      requiere2fa: json['requiere2fa'] == true,
      challengeToken: json['challengeToken']?.toString(),
      totpConfigurado: json['totpConfigurado'] == true,
      otpAuthUri: json['otpAuthUri']?.toString(),
      secretManual: json['secretManual']?.toString(),
      rol: json['rol']?.toString() ?? 'CLIENTE',
    );
  }
}

class CuentaModel {
  final int id;
  final String numeroCuenta;
  final double saldo;
  final String estatus;
  final int clienteId;
  final String nombreCliente;

  const CuentaModel({
    required this.id,
    required this.numeroCuenta,
    required this.saldo,
    required this.estatus,
    required this.clienteId,
    required this.nombreCliente,
  });

  factory CuentaModel.fromJson(Map<String, dynamic> json) {
    return CuentaModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      saldo: (json['saldo'] as num?)?.toDouble() ?? 0.0,
      estatus: json['estatus']?.toString() ?? 'ACTIVA',
      clienteId: (json['clienteId'] as num?)?.toInt() ?? 0,
      nombreCliente: json['nombreCliente']?.toString() ?? '',
    );
  }
}

class ClienteModel {
  final int id;
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String fechaNacimiento;
  final String curp;
  final String rfc;
  final String sexo;
  final String nacionalidad;
  final String estadoCivil;
  final String correoElectronico;
  final String telefonoMovil;
  final String? telefonoAlternativo;
  final String ocupacion;
  final String empresa;
  final double ingresoMensual;
  final bool activo;
  final String calle;
  final String numeroExterior;
  final String? numeroInterior;
  final String colonia;
  final String municipio;
  final String estado;
  final String codigoPostal;
  final List<CuentaModel> cuentas;

  const ClienteModel({
    required this.id,
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.fechaNacimiento,
    required this.curp,
    required this.rfc,
    required this.sexo,
    required this.nacionalidad,
    required this.estadoCivil,
    required this.correoElectronico,
    required this.telefonoMovil,
    this.telefonoAlternativo,
    required this.ocupacion,
    required this.empresa,
    required this.ingresoMensual,
    required this.activo,
    required this.calle,
    required this.numeroExterior,
    this.numeroInterior,
    required this.colonia,
    required this.municipio,
    required this.estado,
    required this.codigoPostal,
    this.cuentas = const [],
  });

  factory ClienteModel.fromJson(Map<String, dynamic> json) {
    return ClienteModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      segundoNombre: json['segundoNombre']?.toString(),
      apellidoPaterno: json['apellidoPaterno']?.toString() ?? '',
      apellidoMaterno: json['apellidoMaterno']?.toString() ?? '',
      fechaNacimiento: _parseDateString(json['fechaNacimiento']),
      curp: json['curp']?.toString() ?? '',
      rfc: json['rfc']?.toString() ?? '',
      sexo: json['sexo']?.toString() ?? '',
      nacionalidad: json['nacionalidad']?.toString() ?? 'MEXICANA',
      estadoCivil: json['estadoCivil']?.toString() ?? '',
      correoElectronico: json['correoElectronico']?.toString() ?? '',
      telefonoMovil: json['telefonoMovil']?.toString() ?? '',
      telefonoAlternativo: json['telefonoAlternativo']?.toString(),
      ocupacion: json['ocupacion']?.toString() ?? '',
      empresa: json['empresa']?.toString() ?? '',
      ingresoMensual: (json['ingresoMensual'] as num?)?.toDouble() ?? 0.0,
      activo: json['activo'] != false,
      calle: json['calle']?.toString() ?? '',
      numeroExterior: json['numeroExterior']?.toString() ?? '',
      numeroInterior: json['numeroInterior']?.toString(),
      colonia: json['colonia']?.toString() ?? '',
      municipio: json['municipio']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      codigoPostal: json['codigoPostal']?.toString() ?? '',
      cuentas: (json['cuentas'] as List? ?? [])
          .whereType<Map>()
          .map((e) => CuentaModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class ColoniaOption {
  final String nombre;
  final String tipo;
  const ColoniaOption({required this.nombre, required this.tipo});

  factory ColoniaOption.fromJson(Map<String, dynamic> json) {
    return ColoniaOption(
      nombre: json['nombre']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? '',
    );
  }
}

class CodigoPostalResponseModel {
  final String codigoPostal;
  final String estado;
  final String municipio;
  final String? ciudad;
  final List<ColoniaOption> colonias;

  const CodigoPostalResponseModel({
    required this.codigoPostal,
    required this.estado,
    required this.municipio,
    this.ciudad,
    required this.colonias,
  });

  factory CodigoPostalResponseModel.fromJson(Map<String, dynamic> json) {
    return CodigoPostalResponseModel(
      codigoPostal: json['codigoPostal']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      municipio: json['municipio']?.toString() ?? '',
      ciudad: json['ciudad']?.toString(),
      colonias: (json['colonias'] as List? ?? [])
          .whereType<Map>()
          .map((e) => ColoniaOption.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CatProductModel {
  final String idProducto;
  final String idServicio;
  final String servicio;
  final String producto;
  final double? precio;
  final String idCatTipoServicio;
  final String nombreCategoria;
  final String tipoFront;
  final String tipoOperacionSugerido;
  final bool hasDigitoVerificador;
  final bool showAyuda;
  final String? tipoReferencia;
  final String? legend;
  final String status;
  final String? imagenUrl;
  final String? imagenAyudaUrl;
  final String? etiquetaReferencia;
  final bool esMontoVariable;

  const CatProductModel({
    required this.idProducto,
    required this.idServicio,
    required this.servicio,
    required this.producto,
    this.precio,
    required this.idCatTipoServicio,
    required this.nombreCategoria,
    required this.tipoFront,
    required this.tipoOperacionSugerido,
    this.hasDigitoVerificador = false,
    this.showAyuda = false,
    this.tipoReferencia,
    this.legend,
    this.status = 'ACTIVE',
    this.imagenUrl,
    this.imagenAyudaUrl,
    this.etiquetaReferencia,
    this.esMontoVariable = false,
  });

  bool get isVariableAmount =>
      esMontoVariable || tipoFront == '2' || precio == null || precio == 0;

  factory CatProductModel.fromJson(Map<String, dynamic> json) {
    return CatProductModel(
      idProducto: json['idProducto']?.toString() ?? '',
      idServicio: json['idServicio']?.toString() ?? '',
      servicio: json['servicio']?.toString() ?? '',
      producto: json['producto']?.toString() ?? '',
      precio: (json['precio'] as num?)?.toDouble(),
      idCatTipoServicio: json['idCatTipoServicio']?.toString() ?? '',
      nombreCategoria: json['nombreCategoria']?.toString() ?? '',
      tipoFront: json['tipoFront']?.toString() ?? '1',
      tipoOperacionSugerido:
          json['tipoOperacionSugerido']?.toString() ?? 'RECARGA',
      hasDigitoVerificador: json['hasDigitoVerificador'] == true,
      showAyuda: json['showAyuda'] == true,
      tipoReferencia: json['tipoReferencia']?.toString(),
      legend: json['legend']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      imagenUrl: json['imagenUrl']?.toString(),
      imagenAyudaUrl: json['imagenAyudaUrl']?.toString(),
      etiquetaReferencia: json['etiquetaReferencia']?.toString(),
      esMontoVariable: json['esMontoVariable'] == true,
    );
  }
}

class FacetItem {
  final String id;
  final String nombre;
  final int total;

  const FacetItem({required this.id, required this.nombre, required this.total});
}

class CatalogoFiltrosModel {
  final List<FacetItem> categorias;
  final List<FacetItem> proveedores;
  final List<String> tiposOperacion;
  final double precioMinimo;
  final double precioMaximo;

  const CatalogoFiltrosModel({
    required this.categorias,
    required this.proveedores,
    required this.tiposOperacion,
    required this.precioMinimo,
    required this.precioMaximo,
  });

  factory CatalogoFiltrosModel.fromJson(Map<String, dynamic> json) {
    final cats = (json['categorias'] as List? ?? [])
        .whereType<Map>()
        .map((e) => FacetItem(
              id: e['idCatTipoServicio']?.toString() ?? '',
              nombre: e['nombre']?.toString() ?? '',
              total: (e['total'] as num?)?.toInt() ?? 0,
            ))
        .toList();
    final provs = (json['proveedores'] as List? ?? [])
        .whereType<Map>()
        .map((e) => FacetItem(
              id: e['idServicio']?.toString() ?? '',
              nombre: e['nombre']?.toString() ?? '',
              total: (e['total'] as num?)?.toInt() ?? 0,
            ))
        .toList();
    return CatalogoFiltrosModel(
      categorias: cats,
      proveedores: provs,
      tiposOperacion: (json['tiposOperacion'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      precioMinimo: (json['precioMinimo'] as num?)?.toDouble() ?? 0.0,
      precioMaximo: (json['precioMaximo'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ComprobantePagoModel {
  final int transaccionId;
  final String numeroCuenta;
  final String idProducto;
  final String? nombreProducto;
  final String idServicio;
  final String? nombreServicio;
  final String? idTxProveedor;
  final String? numAutorizacion;
  final String upc;
  final String? idOperacionCliente;
  final bool bandera;
  final String? telefono;
  final String? referencia;
  final String? pinGiftCard;
  final double monto;
  final double? nuevoSaldoCuenta;
  final String? codigoRespuesta;
  final String? mensajeRespuesta;
  final String estadoTransaccion;
  final String fechaTransaccion;
  final String? correoTitular;
  final String? nombreTitular;
  final String? leyendaProducto;

  const ComprobantePagoModel({
    required this.transaccionId,
    required this.numeroCuenta,
    required this.idProducto,
    this.nombreProducto,
    required this.idServicio,
    this.nombreServicio,
    this.idTxProveedor,
    this.numAutorizacion,
    required this.upc,
    this.idOperacionCliente,
    required this.bandera,
    this.telefono,
    this.referencia,
    this.pinGiftCard,
    required this.monto,
    this.nuevoSaldoCuenta,
    this.codigoRespuesta,
    this.mensajeRespuesta,
    required this.estadoTransaccion,
    required this.fechaTransaccion,
    this.correoTitular,
    this.nombreTitular,
    this.leyendaProducto,
  });

  factory ComprobantePagoModel.fromJson(Map<String, dynamic> json) {
    return ComprobantePagoModel(
      transaccionId: (json['transaccionId'] as num?)?.toInt() ?? 0,
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      idProducto: json['idProducto']?.toString() ?? '',
      nombreProducto: json['nombreProducto']?.toString(),
      idServicio: json['idServicio']?.toString() ?? '',
      nombreServicio: json['nombreServicio']?.toString(),
      idTxProveedor: json['idTxProveedor']?.toString(),
      numAutorizacion: json['numAutorizacion']?.toString(),
      upc: json['upc']?.toString() ?? '',
      idOperacionCliente: json['idOperacionCliente']?.toString(),
      bandera: json['bandera'] == true,
      telefono: json['telefono']?.toString(),
      referencia: json['referencia']?.toString(),
      pinGiftCard: json['pinGiftCard']?.toString(),
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      nuevoSaldoCuenta: (json['nuevoSaldoCuenta'] as num?)?.toDouble(),
      codigoRespuesta: json['codigoRespuesta']?.toString(),
      mensajeRespuesta: json['mensajeRespuesta']?.toString(),
      estadoTransaccion: json['estadoTransaccion']?.toString() ?? 'EN_PROCESO',
      fechaTransaccion: _parseDateString(json['fechaTransaccion']),
      correoTitular: json['correoTitular']?.toString(),
      nombreTitular: json['nombreTitular']?.toString(),
      leyendaProducto: json['leyendaProducto']?.toString(),
    );
  }
}

class ResultadoItemCarritoModel {
  final String idProducto;
  final String nombreProducto;
  final String nombreServicio;
  final int indiceUnidad;
  final double monto;
  final String estado;
  final String? upc;
  final String? numAutorizacion;
  final String? pinGiftCard;
  final String mensaje;
  final bool reembolsado;
  final String? leyendaProducto;

  const ResultadoItemCarritoModel({
    required this.idProducto,
    required this.nombreProducto,
    required this.nombreServicio,
    required this.indiceUnidad,
    required this.monto,
    required this.estado,
    this.upc,
    this.numAutorizacion,
    this.pinGiftCard,
    required this.mensaje,
    required this.reembolsado,
    this.leyendaProducto,
  });

  factory ResultadoItemCarritoModel.fromJson(Map<String, dynamic> json) {
    return ResultadoItemCarritoModel(
      idProducto: json['idProducto']?.toString() ?? '',
      nombreProducto: json['nombreProducto']?.toString() ?? '',
      nombreServicio: json['nombreServicio']?.toString() ?? '',
      indiceUnidad: (json['indiceUnidad'] as num?)?.toInt() ?? 1,
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      estado: json['estado']?.toString() ?? 'RECHAZADA',
      upc: json['upc']?.toString(),
      numAutorizacion: json['numAutorizacion']?.toString(),
      pinGiftCard: json['pinGiftCard']?.toString(),
      mensaje: json['mensaje']?.toString() ?? '',
      reembolsado: json['reembolsado'] == true,
      leyendaProducto: json['leyendaProducto']?.toString(),
    );
  }
}

class ResultadoCarritoPagoModel {
  final String numeroCuenta;
  final int totalSolicitados;
  final int totalExitosos;
  final int totalRechazados;
  final int totalPendientes;
  final double montoCobrado;
  final double montoReembolsado;
  final double nuevoSaldoCuenta;
  final List<ResultadoItemCarritoModel> resultados;

  const ResultadoCarritoPagoModel({
    required this.numeroCuenta,
    required this.totalSolicitados,
    required this.totalExitosos,
    required this.totalRechazados,
    required this.totalPendientes,
    required this.montoCobrado,
    required this.montoReembolsado,
    required this.nuevoSaldoCuenta,
    required this.resultados,
  });

  factory ResultadoCarritoPagoModel.fromJson(Map<String, dynamic> json) {
    return ResultadoCarritoPagoModel(
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      totalSolicitados: (json['totalSolicitados'] as num?)?.toInt() ?? 0,
      totalExitosos: (json['totalExitosos'] as num?)?.toInt() ?? 0,
      totalRechazados: (json['totalRechazados'] as num?)?.toInt() ?? 0,
      totalPendientes: (json['totalPendientes'] as num?)?.toInt() ?? 0,
      montoCobrado: (json['montoCobrado'] as num?)?.toDouble() ?? 0.0,
      montoReembolsado: (json['montoReembolsado'] as num?)?.toDouble() ?? 0.0,
      nuevoSaldoCuenta: (json['nuevoSaldoCuenta'] as num?)?.toDouble() ?? 0.0,
      resultados: (json['resultados'] as List? ?? [])
          .whereType<Map>()
          .map((e) =>
              ResultadoItemCarritoModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CarritoItemResponseModel {
  final CatProductModel product;
  final int quantity;
  final bool selected;
  final String montoVariable;

  const CarritoItemResponseModel({
    required this.product,
    required this.quantity,
    required this.selected,
    this.montoVariable = '',
  });

  factory CarritoItemResponseModel.fromJson(Map<String, dynamic> json) {
    return CarritoItemResponseModel(
      product: CatProductModel.fromJson(
        Map<String, dynamic>.from(json['product'] as Map? ?? {}),
      ),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      selected: json['selected'] != false,
      montoVariable: json['montoVariable']?.toString() ?? '',
    );
  }
}

class CarritoResponseModel {
  final List<CarritoItemResponseModel> items;
  final int totalItemsCount;
  final int totalUnitsCount;
  final int selectedUnitsCount;
  final double selectedTotal;

  const CarritoResponseModel({
    required this.items,
    required this.totalItemsCount,
    required this.totalUnitsCount,
    required this.selectedUnitsCount,
    required this.selectedTotal,
  });

  factory CarritoResponseModel.fromJson(Map<String, dynamic> json) {
    return CarritoResponseModel(
      items: (json['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) =>
              CarritoItemResponseModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalItemsCount: (json['totalItemsCount'] as num?)?.toInt() ?? 0,
      totalUnitsCount: (json['totalUnitsCount'] as num?)?.toInt() ?? 0,
      selectedUnitsCount: (json['selectedUnitsCount'] as num?)?.toInt() ?? 0,
      selectedTotal: (json['selectedTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DepositoCuentaModel {
  final int id;
  final String folio;
  final String numeroCuenta;
  final double monto;
  final double saldoAnterior;
  final double saldoNuevo;
  final String? concepto;
  final String? realizadoPor;
  final String origen;
  final String fechaDeposito;
  final String? nombreTitular;
  final String? correoTitular;

  const DepositoCuentaModel({
    required this.id,
    required this.folio,
    required this.numeroCuenta,
    required this.monto,
    required this.saldoAnterior,
    required this.saldoNuevo,
    this.concepto,
    this.realizadoPor,
    required this.origen,
    required this.fechaDeposito,
    this.nombreTitular,
    this.correoTitular,
  });

  factory DepositoCuentaModel.fromJson(Map<String, dynamic> json) {
    return DepositoCuentaModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      folio: json['folio']?.toString() ?? '',
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      saldoAnterior: (json['saldoAnterior'] as num?)?.toDouble() ?? 0.0,
      saldoNuevo: (json['saldoNuevo'] as num?)?.toDouble() ?? 0.0,
      concepto: json['concepto']?.toString(),
      realizadoPor: json['realizadoPor']?.toString(),
      origen: json['origen']?.toString() ?? 'DEPOSITO_DIRECTO',
      fechaDeposito: _parseDateString(json['fechaDeposito']),
      nombreTitular: json['nombreTitular']?.toString(),
      correoTitular: json['correoTitular']?.toString(),
    );
  }
}

class HistorialDepositosResponseModel {
  final PaginatedResponse<DepositoCuentaModel> pagina;
  final double totalDepositado;
  final int totalOperaciones;
  final double promedioDeposito;

  const HistorialDepositosResponseModel({
    required this.pagina,
    required this.totalDepositado,
    required this.totalOperaciones,
    required this.promedioDeposito,
  });

  factory HistorialDepositosResponseModel.fromJson(Map<String, dynamic> json) {
    return HistorialDepositosResponseModel(
      pagina: PaginatedResponse.fromJson(
        Map<String, dynamic>.from(json['pagina'] as Map? ?? {}),
        DepositoCuentaModel.fromJson,
      ),
      totalDepositado: (json['totalDepositado'] as num?)?.toDouble() ?? 0.0,
      totalOperaciones: (json['totalOperaciones'] as num?)?.toInt() ?? 0,
      promedioDeposito: (json['promedioDeposito'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class UsuarioModel {
  final int id;
  final int? clienteId;
  final String correo;
  final String rol;
  final bool activo;
  final bool bloqueado;
  final bool totpHabilitado;
  final bool sesionActiva;
  final String? plataformaActiva;
  final int intentosFallidosAuth;
  final String? fechaInicioSesion;
  final String? bloqueadoHasta;
  final String? fechaCreacion;
  final String? fechaActualizacion;

  const UsuarioModel({
    required this.id,
    this.clienteId,
    required this.correo,
    required this.rol,
    required this.activo,
    this.bloqueado = false,
    this.totpHabilitado = false,
    this.sesionActiva = false,
    this.plataformaActiva,
    this.intentosFallidosAuth = 0,
    this.fechaInicioSesion,
    this.bloqueadoHasta,
    this.fechaCreacion,
    this.fechaActualizacion,
  });

  factory UsuarioModel.fromJson(Map<String, dynamic> json) {
    return UsuarioModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clienteId: (json['clienteId'] as num?)?.toInt(),
      correo: json['correo']?.toString() ?? '',
      rol: json['rol']?.toString() ?? 'CLIENTE',
      activo: json['activo'] != false,
      bloqueado: json['bloqueado'] == true,
      totpHabilitado: json['totpHabilitado'] == true,
      sesionActiva: json['sesionActiva'] == true,
      plataformaActiva: json['plataformaActiva']?.toString(),
      intentosFallidosAuth:
          (json['intentosFallidosAuth'] as num?)?.toInt() ?? 0,
      fechaInicioSesion: json['fechaInicioSesion'] != null
          ? _parseDateString(json['fechaInicioSesion'])
          : null,
      bloqueadoHasta: json['bloqueadoHasta'] != null
          ? _parseDateString(json['bloqueadoHasta'])
          : null,
      fechaCreacion: json['fechaCreacion'] != null
          ? _parseDateString(json['fechaCreacion'])
          : null,
      fechaActualizacion: json['fechaActualizacion'] != null
          ? _parseDateString(json['fechaActualizacion'])
          : null,
    );
  }
}

class AdminResumenModel {
  final int totalClientes;
  final int clientesActivos;
  final int clientesInactivos;
  final int totalUsuarios;
  final int usuariosActivos;
  final int usuariosBloqueados;
  final int sesionesActivas;
  final int totalAdmins;
  final int totalCuentas;
  final int cuentasActivas;
  final int cuentasBloqueadas;
  final int cuentasInactivas;
  final double saldoGlobalCuentas;
  final int totalTransacciones;
  final int transaccionesExitosas;
  final int transaccionesRechazadas;
  final int transaccionesPendientes;
  final double montoTotalTransaccionesExitosas;
  final int totalDepositos;
  final double montoTotalDepositos;
  final int totalProductos;
  final int productosActivos;
  final int productosInactivos;
  final bool catalogoDisponible;

  const AdminResumenModel({
    required this.totalClientes,
    required this.clientesActivos,
    this.clientesInactivos = 0,
    required this.totalUsuarios,
    this.usuariosActivos = 0,
    this.usuariosBloqueados = 0,
    this.sesionesActivas = 0,
    required this.totalAdmins,
    required this.totalCuentas,
    this.cuentasActivas = 0,
    this.cuentasBloqueadas = 0,
    this.cuentasInactivas = 0,
    required this.saldoGlobalCuentas,
    required this.totalTransacciones,
    required this.transaccionesExitosas,
    required this.transaccionesRechazadas,
    required this.transaccionesPendientes,
    this.montoTotalTransaccionesExitosas = 0.0,
    this.totalDepositos = 0,
    this.montoTotalDepositos = 0.0,
    required this.totalProductos,
    this.productosActivos = 0,
    this.productosInactivos = 0,
    required this.catalogoDisponible,
  });

  factory AdminResumenModel.fromJson(Map<String, dynamic> json) {
    return AdminResumenModel(
      totalClientes: (json['totalClientes'] as num?)?.toInt() ?? 0,
      clientesActivos: (json['clientesActivos'] as num?)?.toInt() ?? 0,
      clientesInactivos: (json['clientesInactivos'] as num?)?.toInt() ?? 0,
      totalUsuarios: (json['totalUsuarios'] as num?)?.toInt() ?? 0,
      usuariosActivos: (json['usuariosActivos'] as num?)?.toInt() ?? 0,
      usuariosBloqueados: (json['usuariosBloqueados'] as num?)?.toInt() ?? 0,
      sesionesActivas: (json['sesionesActivas'] as num?)?.toInt() ?? 0,
      totalAdmins: (json['totalAdmins'] as num?)?.toInt() ?? 0,
      totalCuentas: (json['totalCuentas'] as num?)?.toInt() ?? 0,
      cuentasActivas: (json['cuentasActivas'] as num?)?.toInt() ?? 0,
      cuentasBloqueadas: (json['cuentasBloqueadas'] as num?)?.toInt() ?? 0,
      cuentasInactivas: (json['cuentasInactivas'] as num?)?.toInt() ?? 0,
      saldoGlobalCuentas:
          (json['saldoGlobalCuentas'] as num?)?.toDouble() ?? 0.0,
      totalTransacciones: (json['totalTransacciones'] as num?)?.toInt() ?? 0,
      transaccionesExitosas:
          (json['transaccionesExitosas'] as num?)?.toInt() ?? 0,
      transaccionesRechazadas:
          (json['transaccionesRechazadas'] as num?)?.toInt() ?? 0,
      transaccionesPendientes:
          (json['transaccionesPendientes'] as num?)?.toInt() ?? 0,
      montoTotalTransaccionesExitosas:
          (json['montoTotalTransaccionesExitosas'] as num?)?.toDouble() ?? 0.0,
      totalDepositos: (json['totalDepositos'] as num?)?.toInt() ?? 0,
      montoTotalDepositos:
          (json['montoTotalDepositos'] as num?)?.toDouble() ?? 0.0,
      totalProductos: (json['totalProductos'] as num?)?.toInt() ?? 0,
      productosActivos: (json['productosActivos'] as num?)?.toInt() ?? 0,
      productosInactivos: (json['productosInactivos'] as num?)?.toInt() ?? 0,
      catalogoDisponible: json['catalogoDisponible'] == true,
    );
  }
}

String _parseDateString(dynamic raw) {
  if (raw == null) return '';
  if (raw is String) return raw;
  if (raw is List && raw.length >= 3) {
    final y = raw[0].toString().padLeft(4, '0');
    final m = raw[1].toString().padLeft(2, '0');
    final d = raw[2].toString().padLeft(2, '0');
    if (raw.length >= 5) {
      final hh = raw[3].toString().padLeft(2, '0');
      final mm = raw[4].toString().padLeft(2, '0');
      final ss = raw.length >= 6 ? raw[5].toString().padLeft(2, '0') : '00';
      return '$y-$m-${d}T$hh:$mm:$ss';
    }
    return '$y-$m-$d';
  }
  return raw.toString();
}
