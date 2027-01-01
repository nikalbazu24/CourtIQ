import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'figuras.dart';
import 'tema.dart';

/// Portada con profundidad: el balón cae por el aro y rebota hacia ti; cada bote levanta una capa.
typedef _M = List<List<double>>;
_M _mul(_M a, _M b) => [for (var i = 0; i < 3; i++) [for (var j = 0; j < 3; j++) a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j]]];
_M _eje(double x, double y, double z, double a) {
  final n = math.sqrt(x * x + y * y + z * z), c = math.cos(a), s = math.sin(a), k = 1 - c;
  x /= n; y /= n; z /= n;
  return [[c + x * x * k, x * y * k - z * s, x * z * k + y * s], [y * x * k + z * s, c + y * y * k, y * z * k - x * s], [z * x * k - y * s, z * y * k + x * s, c + z * z * k]];
}

final _pose = _mul(_eje(1, 0, 0, -.26), _mul(_eje(0, 0, 1, -.3), _eje(0, 1, 0, .3)));
const _capas = [
  (1010.0, 610.0, [Color(0xFF8FBAFF), Color(0xFF5C93F5), Color(0xFF2F62CF)], 5.0, .35),
  (1010.0, 505.0, [Color(0xFFFFE6B0), Color(0xFFFFD083), Color(0xFFE39A45)], 10.0, 1.02),
  (1010.0, 398.0, [Color(0xFFFFB368), Color(0xFFFA8B35), Color(0xFFCF5A12)], 18.0, 1.72),
];
// Golpes: momento, x, y del suelo, radio (cerca = grande), altura del bote que sigue.
const _golpes = [(.62, 262.0, 452.0, 21.0, 96.0), (1.3, 118.0, 520.0, 36.0, 170.0), (2.04, 262.0, 606.0, 60.0, 236.0), (2.86, 195.0, 640.0, 90.0, 62.0), (3.32, 195.0, 640.0, 90.0, 20.0), (3.6, 195.0, 640.0, 90.0, 0.0)];
const finIntro = 4.1;

class _B {
  const _B(this.x, this.y, this.r, this.sy, this.h, this.q, {this.aro = false});
  final double x, y, r, sy, h, q;
  final bool aro;
}

_B _balon(double t) {
  final a0 = _golpes[0];
  if (t < a0.$1) {
    final u = t / a0.$1;
    return _B(292 + (a0.$2 - 292) * u * u, 120 + (a0.$3 - a0.$4 - 120) * u * u, a0.$4 - 1, a0.$3, 1 - u, 0, aro: u < .8);
  }
  var i = 0;
  while (i < _golpes.length - 1 && t >= _golpes[i + 1].$1) { i++; }
  final a = _golpes[i];
  if (i == _golpes.length - 1) return _B(a.$2, a.$3 - a.$4, a.$4, a.$3, 0, 0);
  final b = _golpes[i + 1], u = (t - a.$1) / (b.$1 - a.$1), r = 1 / (1 / a.$4 + (1 / b.$4 - 1 / a.$4) * u), sy = a.$3 + (b.$3 - a.$3) * u, al = 4 * a.$5 * u * (1 - u);
  final e = math.min(t - a.$1, b.$1 - t), q = math.max(0.0, 1 - e / .075) * .17 * (i < 3 ? 1 : .35);
  return _B(a.$2 + (b.$2 - a.$2) * u, sy - r - al, r, sy, math.min(1, al / 170), q);
}

class PintaIntro extends CustomPainter {
  PintaIntro(this.t, this.m, this.sh);
  final double t;
  final Offset m;
  final ui.FragmentShader? sh;

  Paint _l(Color c, double w) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = w;

  void _dib(Canvas c, _B b, double dx, double dy) {
    final w = b.r * (1 + b.q * .7), h = b.r * (1 - b.q), r = Rect.fromLTWH(b.x - dx - w, b.y - dy + b.r - 2 * h, w * 2, h * 2);
    final s = sh;
    if (s == null) {
      c.drawOval(r, Paint()..shader = const RadialGradient(center: Alignment(-.4, -.5), radius: 1, colors: [Color(0xFFFFC07A), Color(0xFFF0802D), Color(0xFF8E3B08)], stops: [0, .5, 1]).createShader(r));
      return;
    }
    final a = math.pow(math.max(0.0, finIntro - .5 - t), 1.35) * 2.7;
    final k = _mul(_pose, _mul(_eje(0, 1, 0, -m.dx * .3), _eje(1, .35, .18, a + m.dy * .3)));
    s.setFloat(0, r.width);
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) { s.setFloat(1 + i * 3 + j, k[i][j]); }
    }
    c.save();
    c.translate(r.left, r.top);
    c.scale(1, r.height / r.width);
    c.drawRect(Rect.fromLTWH(0, 0, r.width, r.width), Paint()..shader = s);
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, e = math.max(w / 390, h / 844), mx = m.dx, my = m.dy, todo = Offset.zero & s;
    c.clipRect(todo);
    c.drawRect(todo, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment(0, .4), colors: [Color(0xFF0F2F86), Color(0xFF2259DA), Color(0xFF6FA2FF)], stops: [0, .55, 1]).createShader(todo));
    c.translate(w / 2, h); c.scale(e); c.translate(-195, -844);
    const sol = Offset(195, 470);
    c.drawRect(Rect.fromCircle(center: sol, radius: 330), Paint()..shader = const RadialGradient(colors: [Color(0x8CFFE2AA), Color(0x4096BEFF), Color(0x0096BEFF)], stops: [0, .5, 1]).createShader(Rect.fromCircle(center: sol, radius: 330)));
    final b = _balon(t);
    // Aro al fondo.
    c.save(); c.translate(-mx * 3, -my * 2);
    final red = t > .3 && t < 1 ? math.sin((t - .3) / .7 * math.pi) : 0.0;
    c.drawRect(const Rect.fromLTWH(303, 300, 9, 560), Paint()..color = const Color(0xFF17409F));
    RRect caja(double x, double y) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 112, 78), const Radius.circular(7));
    c.drawRRect(caja(250, 222), Paint()..color = const Color(0xFF1B48AF));
    c.drawRRect(caja(245, 217), Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFC9DCFF), Color(0xFF7FA8F2)]).createShader(const Rect.fromLTWH(250, 214, 110, 86)));
    c.drawRect(const Rect.fromLTWH(277, 243, 40, 30), _l(blanco, 2.5));
    final aro = Rect.fromCenter(center: const Offset(292, 288), width: 62, height: 15);
    c.drawArc(aro, math.pi, math.pi, false, _l(const Color(0xFFB4541A), 4));
    c.restore();
    if (b.aro) _dib(c, b, mx * 3, my * 2);
    c.save(); c.translate(-mx * 3, -my * 2);
    final malla = Path();
    for (var i = 0; i <= 6; i++) {
      final a = -29 + i * 9.7, q = 1 + red * .22;
      malla.moveTo(292 + a, 290 + math.sqrt(math.max(0, 1 - math.pow(a / 31, 2))) * 7);
      malla.quadraticBezierTo(292 + a * .7 * q, 312, 292 + (a * .55 + (i.isOdd ? 5 : -5)) * q, 334 + red * 7);
    }
    c.drawPath(malla, _l(const Color(0xBFFFFFFF), 1.5));
    for (final (y, r) in const [(303.0, 25.0), (318.0, 20.0)]) {
      c.drawArc(Rect.fromCenter(center: Offset(292, y), width: 2 * r * (1 + red * .2), height: 10), 0, math.pi, false, _l(const Color(0xBFFFFFFF), 1.5));
    }
    c.drawArc(aro, 0, math.pi, false, _l(const Color(0xFFF0762A), 4.5));
    c.restore();
    // Cada bote levanta una capa.
    for (var i = 0; i < 3; i++) {
      final (ly, r, col, p, n) = _capas[i];
      final u = ((t - n + (i > 0 ? .28 : .35)) / .62).clamp(0.0, 1.0);
      if (u <= 0) continue;
      final q = u == 1 ? 1.0 : 1 - math.pow(1 - u, 3) * (1 + .55 * math.sin(u * 6.2) * (1 - u)), dy = (1 - q) * (470 - i * 60);
      final o = Offset(195 - mx * p, ly + dy - my * p * .5);
      c.drawCircle(o.translate(0, -7), r, Paint()..color = Color(i > 0 ? 0x6B602C0A : 0x800A226E)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11));
      c.drawCircle(o, r, Paint()..shader = ui.Gradient.linear(Offset(0, o.dy - r), Offset(0, o.dy - r + 230), col, const [0, .35, 1]));
      c.save(); c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
      c.drawCircle(o.translate(0, 3), r, _l(const Color(0x57FFFFFF), 9));
      c.drawCircle(o.translate(0, .5), r, _l(const Color(0xBFFFFFFF), 2.5));
      if (i == 2) {
        c.drawOval(Rect.fromCenter(center: o.translate(0, 62 - r), width: 236, height: 60), _l(const Color(0x80FFFFFF), 4));
        c.drawCircle(o, r - 104, _l(const Color(0x80FFFFFF), 4));
      }
      c.restore();
    }
    for (final g in _golpes.take(4)) {
      final u = (t - g.$1) / .6;
      if (u > 0 && u < 1) c.drawOval(Rect.fromCenter(center: Offset(g.$2, g.$3 - 2), width: 2 * g.$4 * (1 + u * 1.9), height: 2 * g.$4 * (1 + u * 1.9) * .27), _l(Color.fromRGBO(255, 255, 255, .75 * (1 - u)), g.$4 * .09 * (1 - u) + 1));
    }
    if (!b.aro) {
      final sx = b.r * .92 * (1 + b.h * .7);
      c.save(); c.translate(b.x - mx * 20 + b.r * .12, b.sy - b.r * .05 - my * 9); c.scale(1, .24);
      c.drawCircle(Offset.zero, sx, Paint()..shader = ui.Gradient.radial(Offset.zero, sx, [Color.fromRGBO(70, 22, 0, .62 - b.h * .4), Color.fromRGBO(70, 22, 0, .34 - b.h * .22), const Color(0x00461600)], const [0, .55, 1]));
      c.restore();
      _dib(c, b, mx * 20, my * 9);
    }
  }

  @override
  bool shouldRepaint(PintaIntro v) => v.t != t || v.m != m || v.sh != sh;
}

class Portada extends StatefulWidget {
  const Portada({super.key, required this.nuevo, required this.tengo});
  final VoidCallback nuevo, tengo;

  /// La animación completa se ve una vez por apertura; después, tocando la portada.
  static bool vista = false;
  @override
  State<Portada> createState() => _PortadaE();
}

class _PortadaE extends State<Portada> with SingleTickerProviderStateMixin {
  static ui.FragmentProgram? prog;
  ui.FragmentShader? sh;
  late final Ticker tk = createTicker(_pasa);
  double t = 0, base = 0;
  Offset m = Offset.zero, mo = Offset.zero;
  bool lista = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carga());
  }

  Future<void> _carga() async {
    try { prog ??= await ui.FragmentProgram.fromAsset('shaders/balon.frag'); sh = prog!.fragmentShader(); } catch (_) { /* sin él se dibuja un balón simple */ }
    if (!mounted) return;
    setState(() => lista = true);
    if (quieto(context) || Portada.vista) { setState(() => t = finIntro); } else { tk.start(); }
    Portada.vista = true;
  }

  Duration? _ult;
  void _pasa(Duration d) {
    final dt = _ult == null ? 0.0 : math.min(.05, (d - _ult!).inMicroseconds / 1e6);
    _ult = d;
    final nm = m + (mo - m) * .14;
    final quietoYa = t >= finIntro && (mo - m).distance < .01;
    setState(() { t = math.min(finIntro, t + dt); m = quietoYa ? mo : nm; });
    if (quietoYa) { tk.stop(); _ult = null; }
  }

  void _anda() { if (!tk.isActive) { _ult = null; tk.start(); } }
  void _mira(Offset p, Size s) { if (quieto(context)) return; mo = Offset((p.dx / s.width * 2 - 1).clamp(-1, 1), (p.dy / s.height * 2 - 1).clamp(-1, 1)); _anda(); }

  @override
  void dispose() { tk.dispose(); sh?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext c) {
    final s = MediaQuery.sizeOf(c), pad = MediaQuery.paddingOf(c), y = (t - 2.95).clamp(0.0, .5) * 2, lem = salida.transform(((t - 1).clamp(0.0, .5) * 2));
    Widget letra(int j) {
      final a = ((t - .12 - j * .055) / .62).clamp(0.0, 1.0), e = rebote.transform(a), g = ((t - 2.86 - (3 - j) * (3 - j) * .009) / .42).clamp(0.0, 1.0), salto = math.sin(g * math.pi) * -9;
      return Opacity(opacity: (a * 3).clamp(0, 1), child: Transform.translate(offset: Offset(0, (1 - e) * 54 + salto), child: Text('CourtIQ'[j], style: const TextStyle(
        fontFamily: 'Lexend', fontWeight: FontWeight.w800, fontSize: 57, letterSpacing: -2.2, height: 1, color: blanco,
        shadows: [Shadow(offset: Offset(0, 1), color: Color(0xFFDCE8FF)), Shadow(offset: Offset(0, 2), color: Color(0xFFBBD1FF)), Shadow(offset: Offset(0, 3), color: Color(0xFF94B5F8)), Shadow(offset: Offset(0, 4), color: Color(0xFF6E98EC)), Shadow(offset: Offset(0, 5), color: Color(0xFF4C7BDC)), Shadow(offset: Offset(0, 6), color: Color(0xFF315FC4)), Shadow(offset: Offset(0, 11), blurRadius: 14, color: Color(0x99041040))],
      ))));
    }

    Widget boton(String n, VoidCallback al, {bool fuerte = false}) => Semantics(button: true, label: n, excludeSemantics: true, onTap: al, child: GestureDetector(onTap: al, child: Container(
      constraints: BoxConstraints(minHeight: fuerte ? 58 : 52), padding: EdgeInsets.fromLTRB(fuerte ? 22 : 16, 7, 7, 7), alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: fuerte ? const [Color(0xFF2B2E38), Color(0xFF14161C)] : const [blanco, Color(0xFFE9EDF6)]),
        boxShadow: [BoxShadow(offset: const Offset(0, 4), color: fuerte ? const Color(0xFF05060A) : const Color(0xFFB9A08A)), const BoxShadow(offset: Offset(0, 13), blurRadius: 22, color: Color(0x663C1400))],
      ),
      child: fuerte
          ? Row(children: [Expanded(child: Text(n, style: texto(17, blanco, fuerte: true))), Container(width: 43, height: 43, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [blanco, Color(0xFFD9DEEA)])), child: const Center(child: Icono('next', color: tintaOscura, tam: 21, grosor: 2.6)))])
          : Padding(padding: const EdgeInsets.only(right: 9), child: Text(n, style: texto(15.5, tintaOscura, fuerte: true))),
    )));

    return AnnotatedRegion<SystemUiOverlayStyle>(value: barras(true), child: Scaffold(
      backgroundColor: const Color(0xFF1B47B0),
      body: !lista ? null : Listener(
        onPointerMove: (e) => _mira(e.position, s), onPointerHover: (e) => _mira(e.position, s), onPointerUp: (_) { mo = Offset.zero; _anda(); },
        child: Stack(children: [
          Positioned.fill(child: Semantics(image: true, label: 'Un balón cae por el aro y rebota hacia ti', child: GestureDetector(
            onTap: () { if (!quieto(c)) { t = t < finIntro ? finIntro : 0; _anda(); } },
            child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: PintaIntro(t, m, sh))),
          ))),
          Positioned(left: 0, right: 0, top: pad.top + 44, child: IgnorePointer(child: Column(children: [
            Semantics(label: 'CourtIQ', header: true, excludeSemantics: true, child: FittedBox(child: Row(mainAxisSize: MainAxisSize.min, children: [for (var j = 0; j < 7; j++) letra(j)]))),
            const SizedBox(height: 16),
            Opacity(opacity: lem, child: Text('Entrena. Conecta. Evoluciona.', textAlign: TextAlign.center, style: texto(16, blanco, fuerte: true).copyWith(shadows: const [Shadow(offset: Offset(0, 1), blurRadius: 5, color: Color(0x99081850))]))),
          ]))),
          Positioned(left: 18, right: 18, bottom: pad.bottom + 22, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: IgnorePointer(ignoring: y == 0, child: Opacity(opacity: salida.transform(y), child: Transform.translate(offset: Offset(0, 40 * (1 - salida.transform(y))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            boton('Empezar', widget.nuevo, fuerte: true), const SizedBox(height: 14), boton('Ya tengo cuenta', widget.tengo),
          ]))))))),
        ]),
      ),
    ));
  }
}
