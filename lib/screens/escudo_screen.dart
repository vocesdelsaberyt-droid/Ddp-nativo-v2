// lib/screens/escudo_screen.dart
// ═══════════════════════════════════════════════════════════════════
// v14.63 «LA AUTORIDAD» · §4 EL ESCUDO DE RED — el bloqueo de
// dominios en TODOS los navegadores.
//
// La investigación del encargo, hecha interfaz: un VpnService local
// filtra el DNS del sistema — YouTube, TikTok o la página que
// declares caen en CHROME, Firefox, Samsung Internet y cualquier
// WebView, con el navegador SEGUIR VIVO para el resto de la web.
// Aquí el Director lo enciende, concede la VPN (una sola vez) y
// edita SU lista de dominios.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/f_route.dart';
import '../theme/fuego_tokens.dart';

class EscudoScreen extends StatefulWidget {
  const EscudoScreen({super.key});

  @override
  State<EscudoScreen> createState() => _EscudoScreenState();
}

class _EscudoScreenState extends State<EscudoScreen> {
  static const _ch = MethodChannel('fuego/escudo');

  bool _habilitado = false;
  bool _vivo = false;
  bool _preparado = false;
  List<String> _dominios = [];
  final _nuevo = TextEditingController();
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _leer();
  }

  Future<void> _leer() async {
    try {
      final st = await _ch.invokeMethod<Map>('estado');
      if (!mounted) return; // v17.4.0 · el canal puede volver tarde
      final mapa = Map<Object?, Object?>.from(st ?? {});
      setState(() {
        _habilitado = mapa['habilitado'] == true;
        _vivo = mapa['vivo'] == true;
        _preparado = mapa['preparado'] == true;
        _dominios = (mapa['dominios'] as List?)?.cast<String>() ?? [];
        _cargando = false;
      });
    } on PlatformException {
      setState(() => _cargando = false);
    }
  }

  Future<void> _activar(bool on) async {
    try {
      final res = await _ch.invokeMethod<String>('activar', {'on': on});
      if (!mounted) return; // v17.4.0 · el consentimiento tarda
      if (res == 'permiso') {
        // Primera vez: el consentimiento de la VPN (una sola vez en
        // la vida del dispositivo).
        await _ch.invokeMethod<bool>('pedirPermiso');
        await Future.delayed(const Duration(milliseconds: 400));
        await _leer();
        return;
      }
      await _leer();
    } on PlatformException {
      await _leer();
    }
  }

  Future<void> _quitar(String dominio) async {
    final nueva = _dominios.where((d) => d != dominio).toList();
    setState(() => _dominios = nueva);
    await _ch.invokeMethod('setDominios', {'dominios': nueva});
    await _leer();
  }

  Future<void> _anyadir() async {
    final texto = _nuevo.text.trim();
    if (texto.isEmpty) return;
    final nueva = {..._dominios, texto.toLowerCase()}.toList()..sort();
    _nuevo.clear();
    setState(() => _dominios = nueva);
    await _ch.invokeMethod('setDominios', {'dominios': nueva});
    await _leer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FColors.bg,
      appBar: AppBar(
        backgroundColor: FColors.bg,
        title: const Text('EL ESCUDO DE RED',
            style: TextStyle(letterSpacing: 2.2, fontSize: 15)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Bloquea dominios concretos en TODOS los navegadores — '
            'Chrome incluido, y Chrome sigue vivo para el resto de la '
            'web. Un filtro local de DNS: nada sale de tu móvil.',
            style: TextStyle(color: FColors.ink2, fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 16),
          _tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('EL ESCUDO',
                              style: TextStyle(
                                  color: FColors.ink,
                                  fontSize: 13,
                                  letterSpacing: 1.6,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(
                            _cargando
                                ? 'leyendo…'
                                : _vivo
                                    ? 'filtrando ${_dominios.length} dominio(s)'
                                    : _habilitado
                                        ? 'armado — esperando la VPN'
                                        : 'descendido',
                            style:
                                TextStyle(color: FColors.ink2, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Switch(value: _habilitado, onChanged: _activar),
                  ],
                ),
                if (_vivo)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Las webs de tu lista no abren en ningún navegador. '
                      'Los pases web del Navegante abren SU dominio mientras '
                      'vivan.',
                      style:
                          TextStyle(color: FColors.ink2, fontSize: 10.5, height: 1.4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('DOMINIOS BLOQUEADOS · ${_dominios.length}',
              style: TextStyle(
                  color: FColors.ink2,
                  fontSize: 10.5,
                  letterSpacing: 2.4)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in _dominios)
                Chip(
                  backgroundColor: const Color(0xFF151515),
                  side: BorderSide(color: FColors.emberAt(0.2)),
                  label: Text(d,
                      style: const TextStyle(
                          color: FColors.ember, fontSize: 11)),
                  onDeleted: () => _quitar(d),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nuevo,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'ej. netflix.com',
                    hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                    enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white12)),
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: FColors.ember)),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: (_) => _anyadir(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _anyadir,
                icon: const Icon(Icons.add_circle_outline,
                    color: FColors.ember),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'LO HONESTO (los límites de Android):\n'
            '· Puedes apagar la VPN desde ajustes rápidos — FUEGO te '
            'avisará al instante.\n'
            '· Solo puede vivir UNA VPN: si usas otra, el escudo no '
            'puede velar.\n'
            '· El bloqueo absoluto garantizado exigiría Device Owner '
            '(aprovisionar el móvil por ADB) — documentado en el '
            'informe técnico.',
            style: TextStyle(color: Colors.white24, fontSize: 10.5, height: 1.55),
          ),
        ],
      ),
    );
  }

  String get _total => _dominios.length.toString();

  Widget _tarjeta({required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FColors.flameAt(0.12)),
        ),
        child: child,
      );
}
