import 'dart:math' as math;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

/// Cálculo de color: de los dos colores del club salen todos los tonos de la app, con contraste revisado.
const blanco = Color(0xFFFFFFFF), negro = Color(0xFF000000), tintaOscura = Color(0xFF17181C);

Color deHex(String h) => Color(int.parse('FF${h.replaceFirst('#', '')}', radix: 16));
String aHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
Color mezcla(Color a, Color b, double t) => Color.lerp(a, b, t)!;
double _lin(double x) => x <= .03928 ? x / 12.92 : math.pow((x + .055) / 1.055, 2.4).toDouble();
double luz(Color c) => .2126 * _lin(c.r) + .7152 * _lin(c.g) + .0722 * _lin(c.b);
double contraste(Color a, Color b) {
  final x = luz(a), y = luz(b);
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

Color _hasta(Color c, Color a, bool Function(Color) ok) {
  var t = 0.0, x = c;
  while (!ok(x) && t < 1) {
    t += .02;
    x = mezcla(c, a, math.min(1, t));
  }
  return x;
}

int tonoDe(Color c) => HSVColor.fromColor(c).hue.round() % 360;
Color deTono(double t) => HSLColor.fromAHSL(1, t % 360, .78, t > 40 && t < 200 ? .42 : .5).toColor();

const tintes = <(String, String)>[
  ('Azul', '#2257D6'), ('Celeste', '#39A7F0'), ('Turquesa', '#0E9AA0'), ('Verde', '#0B8A5C'), ('Lima', '#8CC63F'),
  ('Amarillo', '#FFC72C'), ('Naranjo', '#F0701C'), ('Rojo', '#D7263D'), ('Granate', '#8E1B3A'), ('Morado', '#6A3BC4'),
  ('Rosado', '#EC5C9A'), ('Dorado', '#C49A3A'), ('Negro', '#1B1D24'), ('Blanco', '#F7F8FB'),
];

/// Los dos colores del club y cómo se mezclan: deg, mit, fra o rib.
class Mezcla {
  const Mezcla(this.a, this.b, this.k);
  final String a, b, k;
  static const base = Mezcla('#2257D6', '#FFC72C', 'deg');
  factory Mezcla.de(Map<String, dynamic>? m) => m == null ? base : Mezcla(m['a'] as String, m['b'] as String, m['k'] as String);
  Map<String, String> get mapa => {'a': a, 'b': b, 'k': k};
  Mezcla con({String? a, String? b, String? k}) => Mezcla(a ?? this.a, b ?? this.b, k ?? this.k);

  /// El color de los botones: el principal, o el segundo si con el principal no se lee el texto blanco.
  String get manda => contraste(deHex(a), blanco) >= 2.9 || contraste(deHex(b), blanco) < 2.9 ? a : b;
  String get aviso => manda != a
      ? 'En los botones usamos el segundo color: con el principal no se lee el texto blanco.'
      : contraste(deHex(a), blanco) < 4.7
          ? 'En los botones oscurecemos un poco el principal para que el texto se lea bien.'
          : 'El texto se lee bien con esta mezcla, de día y de noche.';
}

class Tono {
  const Tono({
    required this.noche, required this.fondo, required this.tarjeta, required this.suave, required this.tinta, required this.medio,
    required this.boton, required this.enBoton, required this.pista, required this.disco, required this.apagado, required this.acento,
    required this.claro, required this.sombra, required this.anillo, required this.halo, required this.g1, required this.g2, required this.g3,
    required this.tinte, required this.enlace, this.mez, this.ribete = blanco, this.letra = blanco, this.contorno,
  });
  final bool noche;
  final Color fondo, tarjeta, suave, tinta, medio, boton, enBoton, pista, disco, apagado;
  final Color acento, claro, sombra, anillo, halo, g1, g2, g3, tinte, enlace, ribete, letra;
  final Color? contorno;
  final Mezcla? mez;

  LinearGradient get aviso => LinearGradient(begin: const Alignment(-1, -.5), end: const Alignment(1, .5), colors: [g1, g2, g3], stops: const [0, .55, 1]);

  static Tono _con(bool noche, {required Color acento, required Color anillo, required Color halo, required Color g1, required Color g2,
          required Color g3, required Color tinte, required Color enlace, Color? claro, Color? sombra, Mezcla? mez, Color ribete = blanco,
          Color letra = blanco, Color? contorno}) =>
      Tono(
        noche: noche, acento: acento, anillo: anillo, halo: halo, g1: g1, g2: g2, g3: g3, tinte: tinte, enlace: enlace, mez: mez,
        claro: claro ?? mezcla(acento, blanco, .46), sombra: sombra ?? mezcla(acento, negro, .26), ribete: ribete, letra: letra, contorno: contorno,
        fondo: Color(noche ? 0xFF0E121B : 0xFFF0F1F4), tarjeta: Color(noche ? 0xFF1A202D : 0xFFFFFFFF), suave: Color(noche ? 0xFF2A3243 : 0xFFEEEFF3),
        tinta: Color(noche ? 0xFFF4F6FB : 0xFF17181C), medio: Color(noche ? 0xFFA8B1C4 : 0xFF5A5E69), boton: Color(noche ? 0xFFF4F6FB : 0xFF17181C),
        enBoton: Color(noche ? 0xFF141923 : 0xFFFFFFFF), pista: Color(noche ? 0xFF333C50 : 0xFFDADCE4), disco: Color(noche ? 0xFF151B27 : 0xFFFFFFFF),
        apagado: Color(noche ? 0xFF76819A : 0xFFA7ABB8),
      );

  factory Tono.de(Mezcla? m, bool noche) {
    if (m == null) {
      return noche
          ? _con(true, acento: const Color(0xFF2C62E4), anillo: const Color(0xFF6FA0FF), halo: const Color(0xFF1E3D86), g1: const Color(0xFF5A3C1C), g2: const Color(0xFF263C78), g3: const Color(0xFF17495F), tinte: const Color(0xFF25386B), enlace: const Color(0xFFA3C2FF))
          : _con(false, acento: const Color(0xFF2257D6), anillo: const Color(0xFF2F68EA), halo: const Color(0xFFCFE0FF), g1: const Color(0xFFFFE3B4), g2: const Color(0xFFDCE6FF), g3: const Color(0xFFC9E6F6), tinte: const Color(0xFFDFE9FF), enlace: const Color(0xFF1F50C8));
    }
    final a = deHex(m.a), b = deHex(m.b), u = deHex(m.manda), o = m.manda == m.a ? b : a;
    final osc = noche ? const Color(0xFF10151F) : blanco, tinta = Color(noche ? 0xFFF4F6FB : 0xFF17181C);
    final tarjeta = Color(noche ? 0xFF1A202D : 0xFFFFFFFF), fondo = Color(noche ? 0xFF0E121B : 0xFFF0F1F4);
    Color suave(Color c, double t) => _hasta(mezcla(c, osc, t), osc, (x) => contraste(x, tinta) >= 5.2);
    final acento = _hasta(noche && luz(u) < .05 ? mezcla(u, blanco, .22) : u, negro, (x) => contraste(x, blanco) >= 4.7);
    final tinte = suave(u, noche ? .66 : .84);
    final n = contraste(a, blanco) >= contraste(a, tintaOscura) ? blanco : tintaOscura;
    final claros = math.max(luz(a), luz(b)) > .55;
    return _con(
      noche, mez: m, acento: acento, tinte: tinte,
      anillo: noche
          ? _hasta(u, blanco, (x) => contraste(x, const Color(0xFF151B27)) >= 4.6)
          : _hasta(u, negro, (x) => contraste(x, blanco) >= 3.6 && contraste(x, const Color(0xFFDADCE4)) >= 2.6),
      enlace: _hasta(u, noche ? blanco : negro, (x) => [tinte, tarjeta, fondo].every((k) => contraste(x, k) >= 4.7)),
      halo: noche ? mezcla(u, const Color(0xFF0E121B), .62) : mezcla(u, blanco, .74),
      g1: suave(o, noche ? .62 : .66), g2: suave(u, noche ? .62 : .82), g3: suave(mezcla(a, b, .5), noche ? .66 : .74),
      ribete: m.k == 'rib' ? b : m.k == 'deg' ? mezcla(b, blanco, .4) : (claros ? tintaOscura : blanco),
      letra: n, contorno: n == blanco ? mezcla(a, negro, .62) : blanco,
    );
  }
}

/// Íconos de la barra del teléfono: claros sobre fondo oscuro y al revés.
SystemUiOverlayStyle barras(bool oscuro) => SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, statusBarIconBrightness: oscuro ? Brightness.light : Brightness.dark,
    statusBarBrightness: oscuro ? Brightness.dark : Brightness.light, systemNavigationBarIconBrightness: oscuro ? Brightness.light : Brightness.dark);

class Tema extends InheritedWidget {
  const Tema({super.key, required this.tono, required super.child});
  final Tono tono;
  static Tono of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Tema>()!.tono;
  @override
  bool updateShouldNotify(Tema v) => v.tono != tono;
}

TextStyle titulo(double t, Color c, {double alto = 1.15}) =>
    TextStyle(fontFamily: 'Lexend', fontWeight: FontWeight.w700, fontSize: t, color: c, letterSpacing: -t * .02, height: alto);
TextStyle texto(double t, Color c, {bool fuerte = false, double alto = 1.35}) =>
    TextStyle(fontFamily: 'Figtree', fontWeight: fuerte ? FontWeight.w700 : FontWeight.w500, fontSize: t, color: c, height: alto);

const salida = Cubic(.2, .8, .2, 1), rebote = Cubic(.3, 1.45, .5, 1), cierre = Cubic(.4, 0, 1, 1);
bool quieto(BuildContext c) => MediaQuery.disableAnimationsOf(c);
