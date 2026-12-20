// lib/screens/rescue_screen.dart
// v15.9.3 · LA CUENTA DE PAPEL — el código de rescate del Director.
// Exportar: muestra el código FUEGO-… con checksum, botón de copiar y
// la guía honesta de qué lleva (y qué no). Importar: pega + valida en
// vivo + restaura con confirmación explícita (pisa el estado actual).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/rescue_code.dart';
import '../theme/fuego_tokens.dart';

class RescueScreen extends StatefulWidget {
  const RescueScreen({super.key});

  @override
  State<RescueScreen> createState() => _RescueScreenState();
}

class _RescueScreenState extends State<RescueScreen> {
  String? _codigo;
  String? _errorExport;
  final _ctrl = TextEditingController();
  String? _importMsg;
  bool _importOk = false;
  bool _trabajando = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _exportar() async {
    setState(() {
      _trabajando = true;
      _errorExport = null;
      _codigo = null;
    });
    try {
      final c = await RescueCode.exportar();
      setState(() => _codigo = c);
    } catch (e) {
      setState(() => _errorExport = 'No se pudo generar: $e');
    } finally {
      setState(() => _trabajando = false);
    }
  }

  Future<void> _importar() async {
    final codigo = _ctrl.text;
    if (!RescueCode.validaFormato(codigo)) {
      setState(() {
        _importMsg = 'El formato no encaja (FUEGO-XXXXX-…). Revisa el pegado.';
        _importOk = false;
      });
      return;
    }
    setState(() => _trabajando = true);
    try {
      final n = await RescueCode.importar(codigo, sobrescribir: true);
      setState(() {
        _importMsg =
            'Casa restaurada: $n claves de vuelta. Reinicia FUEGO para '
            'ver el fuego, la racha y la tregua.';
        _importOk = true;
      });
    } catch (e) {
      setState(() {
        _importMsg = e.toString().replaceFirst(RegExp(r'^[^:]+:\s*'), '');
        _importOk = false;
      });
    } finally {
      setState(() => _trabajando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valido = RescueCode.validaFormato(_ctrl.text);
    return Scaffold(
      backgroundColor: FColors.bg,
      appBar: AppBar(
        backgroundColor: FColors.bg,
        elevation: 0,
        title: const Text(
          'Código de rescate',
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 2),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ─── QUÉ ES ───
          Text(
            'LA CUENTA DE PAPEL',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                color: FColors.ink2),
          ),
          const SizedBox(height: 6),
          Text(
            'Tu fuego, tu racha, tus pases, la tregua y tu casa — en un '
            'código que cabe en un papel. Si cambias de móvil (o desinstalas '
            'por lo que sea), lo importas y la casa sigue viva.',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                height: 1.55,
                color: FColors.ink2),
          ),
          const SizedBox(height: 18),

          // ─── EXPORTAR ───
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GUARDAR MI CASA',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                      color: FColors.leaf),
                ),
                const SizedBox(height: 8),
                if (_codigo == null && _errorExport == null)
                  Text(
                    _trabajando ? 'Generando…' : 'Genera el código y cópialo '
                        'en un sitio seguro (notas, papel, tu correo).',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w300,
                        height: 1.5,
                        color: FColors.ink2),
                  ),
                if (_errorExport != null)
                  Text(_errorExport!,
                      style: TextStyle(
                          fontSize: 11.5, color: FColors.ash)),
                if (_codigo != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FColors.scrim(0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: FColors.ink3, width: 0.5),
                    ),
                    child: SelectableText(
                      _codigo!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.2,
                        height: 1.8,
                        color: FColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lleva: fuego, racha, pases, tregua, economía, monje, '
                    'Liga y tu nombre de casa. NO lleva: apps elegidas ni '
                    'historial del Navegante.',
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w300,
                        height: 1.5,
                        color: FColors.ink2),
                  ),
                  const SizedBox(height: 10),
                  _btn(
                    'Copiar código',
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _codigo!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Código copiado'),
                            duration: Duration(seconds: 2)),
                      );
                    },
                  ),
                ],
                if (_codigo == null && _errorExport == null) ...[
                  const SizedBox(height: 10),
                  _btn('Generar mi código', onTap: _exportar),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ─── IMPORTAR ───
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RESTAURAR EN OTRO MÓVIL',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                      color: FColors.leaf),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _ctrl,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9\- ]')),
                  ],
                  decoration: InputDecoration(
                    hintText: 'FUEGO-XXXXX-XXXXX-…',
                    hintStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w300,
                        color: FColors.ink2),
                    filled: true,
                    fillColor: FColors.scrim(0.07),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: FColors.ink3, width: 0.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: FColors.ink3, width: 0.5),
                    ),
                  ),
                  style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 1.2,
                      color: FColors.ink),
                ),
                const SizedBox(height: 8),
                if (_importMsg != null)
                  Text(
                    _importMsg!,
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: _importOk ? FColors.leaf : FColors.ash),
                  ),
                const SizedBox(height: 10),
                _btn(
                  'Restaurar (pisa el estado actual)',
                  onTap: (valido && !_trabajando) ? _importar : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'El código es tuyo y de tu papel: FUEGO no lo sube a ningún '
            'sitio. Si lo pierdes y pierdes el móvil, la casa se apaga — '
            'cópialo dos veces.',
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w300,
                height: 1.5,
                color: FColors.ink2),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FColors.scrim(0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FColors.ink3, width: 0.5),
        ),
        child: child,
      );

  Widget _btn(String label, {VoidCallback? onTap}) => SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: onTap != null ? FColors.leaf : FColors.ink3,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
              color: onTap != null ? FColors.bg : FColors.ink2,
            ),
          ),
        ),
      );
}
