import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class ProfileApi {
  final ApiClient _client;
  ProfileApi(this._client);

  Future<ClienteModel> getMyProfile() async {
    final res = await _client.post('/clientes/mi-perfil');
    final api = ApiResponse<ClienteModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ClienteModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<ClienteModel> updateProfile(Map<String, dynamic> payload) async {
    final res = await _client.patch('/clientes/actualizar', data: payload);
    final api = ApiResponse<ClienteModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ClienteModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<void> deactivateProfile(int id) async {
    await _client.post('/clientes/desactivar', data: {'id': id});
  }
}
