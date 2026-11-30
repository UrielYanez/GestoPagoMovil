import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_error.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';
import '../../core/validation/validators.dart';
import '../models/api_models.dart';

class GpCpAddressSelector extends StatefulWidget {
  final TextEditingController cpController;
  final TextEditingController coloniaController;
  final TextEditingController municipioController;
  final TextEditingController estadoController;
  final String? cpError;
  final String? coloniaError;
  final String? municipioError;
  final String? estadoError;
  final VoidCallback? onChanged;

  const GpCpAddressSelector({
    super.key,
    required this.cpController,
    required this.coloniaController,
    required this.municipioController,
    required this.estadoController,
    this.cpError,
    this.coloniaError,
    this.municipioError,
    this.estadoError,
    this.onChanged,
  });

  @override
  State<GpCpAddressSelector> createState() => _GpCpAddressSelectorState();
}

class _GpCpAddressSelectorState extends State<GpCpAddressSelector> {
  List<ColoniaOption> _colonias = [];
  bool _loading = false;
  String? _lookupMessage;
  String _lastCpQueried = '';

  @override
  void initState() {
    super.initState();
    final initialCp = widget.cpController.text.trim();
    if (GpValidators.regexCp5.hasMatch(initialCp)) {
      _lookupCp(initialCp, preserveExistingColonia: true);
    }
  }

  Future<void> _lookupCp(String cp, {bool preserveExistingColonia = false}) async {
    if (_lastCpQueried == cp && !preserveExistingColonia) return;
    _lastCpQueried = cp;
    setState(() {
      _loading = true;
      _lookupMessage = null;
    });
    try {
      final api = context.read<ApiClient>();
      final res = await api.post(
        '/catalogos/codigo-postal',
        data: {'codigoPostal': cp},
      );
      final parsed = ApiResponse<CodigoPostalResponseModel>.fromJson(
        Map<String, dynamic>.from(res.data as Map),
        (raw) =>
            CodigoPostalResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
      final info = parsed.datos;
      if (!mounted) return;
      if (info != null) {
        widget.municipioController.text = info.municipio;
        widget.estadoController.text = info.estado;
        setState(() {
          _colonias = info.colonias;
          if (!preserveExistingColonia && info.colonias.length == 1) {
            widget.coloniaController.text = info.colonias.first.nombre;
          } else if (!preserveExistingColonia &&
              !info.colonias.any((c) => c.nombre == widget.coloniaController.text)) {
            widget.coloniaController.text = '';
          }
          _lookupMessage = info.colonias.isEmpty
              ? 'Sin colonias registradas; puedes escribirla manualmente.'
              : null;
        });
        widget.onChanged?.call();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _colonias = [];
        _lookupMessage = extractApiError(e).message;
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentColonia = widget.coloniaController.text;
    final coloniaNames = _colonias.map((c) => c.nombre).toSet().toList();
    if (currentColonia.isNotEmpty &&
        coloniaNames.isNotEmpty &&
        !coloniaNames.contains(currentColonia)) {
      coloniaNames.insert(0, currentColonia);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.cpController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          onChanged: (val) {
            widget.onChanged?.call();
            if (val.length == 5) {
              _lookupCp(val);
            } else if (_colonias.isNotEmpty || _lookupMessage != null) {
              setState(() {
                _colonias = [];
                _lookupMessage = null;
                _lastCpQueried = '';
              });
            }
          },
          decoration: InputDecoration(
            labelText: 'Código Postal (5 dígitos) *',
            hintText: 'Ej. 01000',
            errorText: widget.cpError,
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: GpColors.accent,
                      ),
                    ),
                  )
                : null,
          ),
        ),
        if (_lookupMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _lookupMessage!,
            style: TextStyle(fontSize: 11.5, color: context.gpMuted),
          ),
        ],
        const SizedBox(height: 12),
        if (coloniaNames.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: coloniaNames.contains(currentColonia) ? currentColonia : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Colonia / Asentamiento *',
              errorText: widget.coloniaError,
            ),
            hint: const Text('Selecciona tu colonia'),
            items: coloniaNames
                .map(
                  (name) => DropdownMenuItem<String>(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                widget.coloniaController.text = val;
                widget.onChanged?.call();
              }
            },
          )
        else
          TextField(
            controller: widget.coloniaController,
            onChanged: (_) => widget.onChanged?.call(),
            decoration: InputDecoration(
              labelText: 'Colonia / Asentamiento *',
              hintText: 'Ingresa el CP o escribe la colonia',
              errorText: widget.coloniaError,
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: widget.municipioController,
                onChanged: (_) => widget.onChanged?.call(),
                decoration: InputDecoration(
                  labelText: 'Municipio / Alcaldía *',
                  errorText: widget.municipioError,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: widget.estadoController,
                onChanged: (_) => widget.onChanged?.call(),
                decoration: InputDecoration(
                  labelText: 'Estado *',
                  errorText: widget.estadoError,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
