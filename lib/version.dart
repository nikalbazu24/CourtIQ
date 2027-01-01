import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'piezas.dart';

/// Versión instalada. La escribe el compilador con --dart-define.
const versionApp = String.fromEnvironment('VERSION', defaultValue: '0.0.0');

bool masNueva(String a, String b) {
  List<int> n(String s) => [for (final x in s.replaceAll(RegExp('[^0-9.]'), '').split('.')) int.tryParse(x) ?? 0];
  final x = n(a), y = n(b);
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q;
  }
  return false;
}

/// Avisa si hay una versión más nueva en GitHub Releases.
class AvisoVersion extends StatefulWidget {
  const AvisoVersion({super.key});
  @override
  State<AvisoVersion> createState() => _AvisoVersionE();
}

class _AvisoVersionE extends State<AvisoVersion> {
  static String? nueva;
  static bool visto = false;
  @override
  void initState() { super.initState(); if (!visto && versionApp != '0.0.0') _mira(); }
  Future<void> _mira() async {
    visto = true;
    final h = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final q = await (await h.getUrl(Uri.parse('https://api.github.com/repos/nikalbazu24/courtiq/releases/latest'))).close();
      if (q.statusCode != 200) return;
      final v = '${(jsonDecode(await q.transform(utf8.decoder).join()) as Map)['tag_name'] ?? ''}';
      if (masNueva(v, versionApp) && mounted) setState(() => nueva = v);
    } catch (_) { /* sin conexión no se avisa */ } finally { h.close(); }
  }

  @override
  Widget build(BuildContext c) => nueva == null ? const SizedBox(width: double.infinity) : Aviso('Hay una versión nueva de CourtIQ.', accion: 'Bajar', al: () => launchUrl(Uri.parse('https://github.com/nikalbazu24/courtiq/releases/latest'), mode: LaunchMode.externalApplication));
}
