import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'iconos.dart';
import 'tema.dart';

/// Lector mínimo de trazos SVG en coordenadas absolutas o relativas.
Path trazo(String d) {
  final p = Path(), t = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(d).map((m) => m[0]!).toList();
  var i = 0, x = 0.0, y = 0.0, sx = 0.0, sy = 0.0, cx = 0.0, cy = 0.0, op = 'M', ant = '';
  double n() => double.parse(t[i++]);
  while (i < t.length) {
    if (RegExp('[A-Za-z]').hasMatch(t[i])) op = t[i++];
    final r = op == op.toLowerCase(), ox = r ? x : 0.0, oy = r ? y : 0.0;
    switch (op.toUpperCase()) {
      case 'M':
        x = ox + n(); y = oy + n(); sx = x; sy = y;
        p.moveTo(x, y);
        ant = 'M';
        op = r ? 'l' : 'L';
        continue;
      case 'L': x = ox + n(); y = oy + n(); p.lineTo(x, y);
      case 'H': x = ox + n(); p.lineTo(x, y);
      case 'V': y = oy + n(); p.lineTo(x, y);
      case 'C':
        final a = ox + n(), b = oy + n();
        cx = ox + n(); cy = oy + n(); x = ox + n(); y = oy + n();
        p.cubicTo(a, b, cx, cy, x, y);
      case 'S':
        final a = 'CS'.contains(ant) && ant.isNotEmpty ? 2 * x - cx : x, b = 'CS'.contains(ant) && ant.isNotEmpty ? 2 * y - cy : y;
        cx = ox + n(); cy = oy + n(); x = ox + n(); y = oy + n();
        p.cubicTo(a, b, cx, cy, x, y);
      case 'Q':
        cx = ox + n(); cy = oy + n(); x = ox + n(); y = oy + n();
        p.quadraticBezierTo(cx, cy, x, y);
      case 'A':
        final rx = n(), ry = n(), g = n(), l = n() == 1, s = n() == 1;
        x = ox + n(); y = oy + n();
        p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx, ry), rotation: g, largeArc: l, clockwise: s);
      case 'Z': p.close(); x = sx; y = sy;
    }
    ant = op.toUpperCase();
  }
  return p;
}

final Map<String, Path> _hechos = {};

class Icono extends StatelessWidget {
  const Icono(this.n, {super.key, this.tam = 20, this.color, this.grosor = 2});
  final String n;
  final double tam, grosor;
  final Color? color;
  @override
  Widget build(BuildContext c) =>
      CustomPaint(size: Size.square(tam), painter: _PintaIcono(_hechos.putIfAbsent(n, () => trazo(trazos[n]!)), color ?? Tema.of(c).tinta, grosor));
}

class _PintaIcono extends CustomPainter {
  _PintaIcono(this.p, this.c, this.g);
  final Path p;
  final Color c;
  final double g;
  @override
  void paint(Canvas k, Size s) {
    k.scale(s.width / 24);
    k.drawPath(p, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = g..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }
  @override
  bool shouldRepaint(_PintaIcono v) => v.p != p || v.c != c || v.g != g;
}

final _escudo = trazo('M177 82L229 98V146C229 184 206 210 177 224C148 210 125 184 125 146V98Z');
final _costura = trazo('M177 94L218 107V146C218 176 200 198 177 210C154 198 136 176 136 146V107Z');
final _camiseta = trazo('M148 86L118 102L126 140L142 134V222H212V134L228 140L236 102L206 86C202 106 152 106 148 86Z');
final _pelota = trazo('M177 123V177M150 150H204M158 131C169 142 169 158 158 169M196 131C185 142 185 158 196 169');
final _llave = trazo('M177 92A30 30 0 1 0 177 152A30 30 0 1 0 177 92ZM177 110A12 12 0 1 1 177 134A12 12 0 1 1 177 110ZM168 148H186V218H168ZM186 176H206V190H186ZM186 200H200V214H186Z')..fillType = PathFillType.evenOdd;

final _cuello = Path.combine(PathOperation.difference, Path()..addRect(const Rect.fromLTWH(0, 0, 354, 292)), trazo('M147 70V86C151 107 203 107 207 86V70Z'));

void _relleno(Canvas k, Path p, Tono t, {bool cuello = false}) {
  final r = p.getBounds(), m = t.mez;
  k.save();
  if (cuello) k.clipPath(_cuello);
  k.drawPath(p.shift(const Offset(4, 6)), Paint()..color = t.sombra);
  k.restore();
  Shader g(List<Color> c, List<double> s, [Alignment a = Alignment.topLeft, Alignment b = Alignment.bottomRight]) =>
      LinearGradient(begin: a, end: b, colors: c, stops: s).createShader(r);
  if (m == null) {
    k.drawPath(p, Paint()..shader = g([t.acento, t.sombra], const [0, 1]));
    return;
  }
  final a = deHex(m.a), b = deHex(m.b);
  k.drawPath(p, switch (m.k) {
    'deg' => Paint()..shader = g([a, b], const [.34, .68], const Alignment(-.8, -1), const Alignment(.7, 1)),
    'mit' => Paint()..shader = g([a, a, b, b], const [0, .5, .5, 1], Alignment.centerLeft, Alignment.centerRight),
    'fra' => Paint()..shader = g([a, a, b, b, a, a], const [0, .38, .38, .62, .62, 1], const Alignment(-1, -.8), const Alignment(1, .8)),
    _ => Paint()..color = a,
  });
  k.drawPath(p, Paint()..shader = g(const [Color(0x38FFFFFF), Color(0x00FFFFFF), Color(0x38000000)], const [0, .5, 1]));
}

void _letras(Canvas k, String s, Offset centro, double tam, Tono t) {
  for (final f in [if (t.contorno != null) true, false]) {
    final st = TextStyle(fontFamily: 'Lexend', fontWeight: FontWeight.w700, fontSize: tam, letterSpacing: tam > 30 ? -2 : 0,
        foreground: Paint()
          ..color = f ? t.contorno! : t.letra
          ..style = f ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round);
    final p = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)..layout();
    p.paint(k, centro - Offset(p.width / 2, p.height / 2));
  }
}

/// El anillo: cada tramo cuenta algo. Lienzo de 354 por 292, como en el diseño.
class _PintaAnillo extends CustomPainter {
  _PintaAnillo(this.t, this.n, this.on, this.fig, this.nombre, this.numero, this.av, this.cae) : super(repaint: Listenable.merge([av]));
  final Tono t;
  final int n, on;
  final String fig, nombre, numero;
  final Animation<double> av;
  final bool cae;
  @override
  void paint(Canvas k, Size s) {
    k.scale(s.width / 354);
    const c = Offset(177, 152);
    k.drawCircle(c, 168, Paint()..shader = RadialGradient(colors: [t.halo.withValues(alpha: .9), t.halo.withValues(alpha: 0)], stops: const [.5, 1]).createShader(Rect.fromCircle(center: c, radius: 168)));
    k.drawCircle(c, 112, Paint()..color = t.disco);
    final sep = n == 1 ? 0.0 : (n > 20 ? 5.0 : 7.0) + 5.9, paso = 360 / n;
    for (var i = 0; i < n; i++) {
      final a = (-90 + i * paso + sep / 2) * math.pi / 180, b = (paso - sep) * math.pi / 180;
      final r = Rect.fromCircle(center: c, radius: 118), q = Paint()..style = PaintingStyle.stroke..strokeWidth = 12..strokeCap = StrokeCap.round;
      k.drawArc(r, a, b, false, q..color = t.pista);
      final u = ((av.value * 1400 - 120 - i * 22) / 300).clamp(0.0, 1.0), e = salida.transform(u);
      if (i < on && e > 0) k.drawArc(r, a, b * e, false, q..color = t.anillo);
    }
    k.drawOval(Rect.fromCenter(center: const Offset(177, 229), width: 128, height: 20),
        Paint()..shader = const RadialGradient(colors: [Color(0x55000000), Color(0x00000000)]).createShader(Rect.fromCenter(center: const Offset(177, 229), width: 128, height: 128)));
    if (fig == 'nada') return;
    final f = cae ? salida.transform((av.value * 1400 / 560).clamp(0.0, 1.0)) : 1.0;
    k.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, f.clamp(0.0, 1.0)));
    k.translate(0, -34 * (1 - f));
    if (fig == 'camiseta') {
      k.translate(177, 154); k.scale(1.24); k.translate(-177, -154);
      _relleno(k, _camiseta, t, cuello: true);
      final b = Paint()..color = t.ribete..style = PaintingStyle.stroke;
      k.save(); k.clipPath(_camiseta);
      k.drawPath(trazo('M148 86C152 106 202 106 206 86'), b..strokeWidth = 9);
      k.drawPath(trazo('M150.5 128V222M203.5 128V222'), b..strokeWidth = 4.5);
      k.restore();
      _letras(k, nombre, const Offset(177, 120), math.min(14, 116 / math.max(5, nombre.length)), t);
      _letras(k, numero, const Offset(177, 166), numero.length > 1 ? 46 : 54, t);
    } else if (fig == 'escudo') {
      _relleno(k, _escudo, t);
      final m = _costura.computeMetrics().first;
      for (var d = 0.0; d < m.length; d += 13) {
        k.drawPath(m.extractPath(d, d + 7), Paint()..color = t.ribete.withValues(alpha: .85)..style = PaintingStyle.stroke..strokeWidth = 3);
      }
      const o = Offset(177, 150);
      k.drawCircle(o, 27, Paint()..shader = const RadialGradient(center: Alignment(-.4, -.5), radius: 1.1, colors: [Color(0xFFFFC07A), Color(0xFFF0802D)]).createShader(Rect.fromCircle(center: o, radius: 27)));
      k.drawPath(_pelota, Paint()..color = const Color(0xFF6E2A06)..style = PaintingStyle.stroke..strokeWidth = 2.2);
    } else if (fig == 'llave') {
      k.translate(177, 154); k.rotate((1 - f) * -1.6 + .5); k.translate(-177, -154);
      _relleno(k, _llave, t);
    }
    k.restore();
  }
  @override
  bool shouldRepaint(_PintaAnillo v) => v.t != t || v.n != n || v.on != on || v.fig != fig || v.nombre != nombre || v.numero != numero;
}

class Anillo extends StatefulWidget {
  const Anillo({super.key, this.n = 1, this.on = 1, this.fig = 'escudo', this.logo, this.nombre = '', this.numero = '', this.l1 = '', this.l2 = '', this.r1 = '', this.r2 = '', this.centro});
  final int n, on;
  final String fig, nombre, numero, l1, l2, r1, r2;
  final Uint8List? logo;
  final Widget? centro;
  @override
  State<Anillo> createState() => _AnilloE();
}

class _AnilloE extends State<Anillo> with SingleTickerProviderStateMixin {
  late final av = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  bool ya = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ya) return;
    ya = true;
    quieto(context) ? av.value = 1 : av.forward();
  }
  @override
  void dispose() { av.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final t = Tema.of(context), w = widget;
    Widget dato(String a, String b, CrossAxisAlignment e) => Column(crossAxisAlignment: e, mainAxisSize: MainAxisSize.min, children: [
      if (a.isNotEmpty) AnimatedSwitcher(duration: const Duration(milliseconds: 320), child: Text(a, key: ValueKey(a), style: titulo(a.length > 6 ? 20 : 23, t.tinta))),
      if (b.isNotEmpty) Text(b, style: texto(13, t.medio, alto: 1.25)),
    ]);
    return Semantics(
      container: true, label: [w.l1, w.l2, w.r1, w.r2].where((x) => x.isNotEmpty).join(' '),
      child: ExcludeSemantics(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: AspectRatio(aspectRatio: 354 / 292, child: Stack(children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _PintaAnillo(t, w.n, w.on, w.logo != null || w.centro != null ? 'nada' : w.fig, w.nombre, w.numero, av, true)))),
        if (w.logo != null) Align(alignment: const Alignment(0, .02), child: FractionallySizedBox(widthFactor: .45, heightFactor: .55, child: FadeTransition(opacity: CurvedAnimation(parent: av, curve: const Interval(0, .4, curve: salida)), child: Image.memory(w.logo!, fit: BoxFit.contain, gaplessPlayback: true)))),
        if (w.centro != null) Align(alignment: const Alignment(0, .02), child: w.centro),
        Positioned(left: 4, top: 0, child: dato(w.l1, w.l2, CrossAxisAlignment.start)),
        Positioned(right: 4, top: 0, child: dato(w.r1, w.r2, CrossAxisAlignment.end)),
      ]))))),
    );
  }
}

/// La cancha de Inicio, con un tramo por jugador.
class Cancha extends StatefulWidget {
  const Cancha({super.key, required this.n, required this.on, required this.l1, required this.l2, required this.r1, required this.r2});
  final int n, on;
  final String l1, l2, r1, r2;
  @override
  State<Cancha> createState() => _CanchaE();
}

class _CanchaE extends State<Cancha> with SingleTickerProviderStateMixin {
  static String? dibujo;
  late final av = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool ya = false;
  @override
  void initState() {
    super.initState();
    if (dibujo == null) rootBundle.loadString('assets/dibujos/cancha.svg').then((s) { dibujo = s; if (mounted) setState(() {}); });
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!ya) { ya = true; quieto(context) ? av.value = 1 : av.forward(); }
  }
  @override
  void dispose() { av.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final t = Tema.of(context), w = widget;
    Widget dato(String a, String b, CrossAxisAlignment e) => Column(crossAxisAlignment: e, children: [Text(a, style: titulo(a.length > 6 ? 20 : 23, t.tinta)), Text(b, style: texto(13, t.medio, alto: 1.25))]);
    return Semantics(container: true, label: '${w.l1} ${w.l2}, ${w.r1} ${w.r2}', child: ExcludeSemantics(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: AspectRatio(aspectRatio: 354 / 356, child: Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _PintaArco(t, math.max(1, w.n), w.on, av)))),
      if (dibujo != null) Positioned.fill(child: SvgPicture.string(dibujo!.replaceAll('@a2@', aHex(t.sombra)).replaceAll('@ring@', aHex(t.anillo)).replaceAll('@zona@', aHex(t.acento)))),
      Positioned(left: 4, top: 16, child: dato(w.l1, w.l2, CrossAxisAlignment.start)),
      Positioned(right: 4, top: 16, child: dato(w.r1, w.r2, CrossAxisAlignment.end)),
    ]))))));
  }
}

class _PintaArco extends CustomPainter {
  _PintaArco(this.t, this.n, this.on, this.av) : super(repaint: av);
  final Tono t;
  final int n, on;
  final Animation<double> av;
  @override
  void paint(Canvas k, Size s) {
    k.scale(s.width / 354);
    const c = Offset(177, 196);
    k.drawCircle(c, 185, Paint()..shader = RadialGradient(colors: [t.halo.withValues(alpha: .9), t.halo.withValues(alpha: 0)], stops: const [.5, 1]).createShader(Rect.fromCircle(center: c, radius: 185)));
    k.drawCircle(c, 127, Paint()..color = t.disco);
    final paso = 262 / n, sep = n == 1 ? 0.0 : math.min(12.0, paso * .45);
    for (var i = 0; i < n; i++) {
      final a = (139 + i * paso + sep / 2) * math.pi / 180, b = (paso - sep) * math.pi / 180;
      final q = Paint()..style = PaintingStyle.stroke..strokeWidth = 12..strokeCap = StrokeCap.round, r = Rect.fromCircle(center: c, radius: 130);
      k.drawArc(r, a, b, false, q..color = t.pista);
      final e = salida.transform(((av.value * 1100 - 120 - i * 22) / 300).clamp(0.0, 1.0));
      if (i < on && e > 0) k.drawArc(r, a, b * e, false, q..color = t.anillo);
    }
  }
  @override
  bool shouldRepaint(_PintaArco v) => v.t != t || v.n != n || v.on != on;
}
