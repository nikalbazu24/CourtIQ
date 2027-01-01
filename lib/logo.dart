import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'tema.dart';

/// Logo del club: abre la imagen, la encuadra, le quita el fondo parejo y saca sus colores.
/// Las cuentas corren aparte para no trabar la pantalla.
typedef _V = (double, double, double);

double _l(int v) {
  final x = v / 255;
  return x <= .04045 ? x / 12.92 : math.pow((x + .055) / 1.055, 2.4).toDouble();
}

final _lin = List<double>.generate(256, _l);
double _cb(double x) => math.pow(math.max(0, x), 1 / 3).toDouble();
_V oklab(int r, int g, int b) {
  final x = _lin[r], y = _lin[g], z = _lin[b];
  final l = _cb(.4122214708 * x + .5363325363 * y + .0514459929 * z), m = _cb(.2119034982 * x + .6806995451 * y + .1073969566 * z), s = _cb(.0883024619 * x + .2817188376 * y + .6299787005 * z);
  return (.2104542553 * l + .793617785 * m - .0040720468 * s, 1.9779984951 * l - 2.428592205 * m + .4505937099 * s, .0259040371 * l + .7827717662 * m - .808675766 * s);
}

double _h(double a, double b) => math.sqrt(a * a + b * b);
double _d(_V a, _V b) => math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2) + math.pow(a.$3 - b.$3, 2));
int _med(List<int> l) => (l..sort())[l.length >> 1];

/// El color que manda en el borde, si es parejo.
List<int>? _fondo(Uint8List d, int n) {
  final v = <List<int>>[];
  var tot = 0;
  for (var i = 0; i < n; i++) {
    for (final (x, y) in [(i, 1), (i, n - 2), (1, i), (n - 2, i)]) {
      final k = (y * n + x) * 4;
      tot++;
      if (d[k + 3] >= 60) v.add([d[k], d[k + 1], d[k + 2]]);
    }
  }
  if (v.length < tot * .5) return null;
  final c = [for (var j = 0; j < 3; j++) _med([for (final p in v) p[j]])], q = oklab(c[0], c[1], c[2]);
  return v.where((p) => _d(oklab(p[0], p[1], p[2]), q) < .1).length > tot * .62 ? c : null;
}

/// Foto de un papel o una polera clara: se corrige la luz para que lo blanco sea blanco.
List<int> _luzB(Uint8List d, List<int> c) {
  final q = oklab(c[0], c[1], c[2]);
  if (c.reduce(math.max) < 120 || _h(q.$2, q.$3) > .095) return c;
  for (var k = 0; k < d.length; k += 4) {
    for (var j = 0; j < 3; j++) {
      d[k + j] = math.min(255, (d[k + j] * 250 / c[j]).round());
    }
  }
  return [250, 250, 250];
}

/// Borra el fondo desde los bordes hacia adentro; lo blanco de adentro del logo se queda.
void _borra(Uint8List d, int n, List<int> c, double tol) {
  final q = oklab(c[0], c[1], c[2]), v = Uint8List(n * n), p = <int>[], pl = tol > .05 ? .42 : 1.0;
  void pon(int i) {
    if (v[i] != 0) return;
    var t = 0.0;
    if (d[i * 4 + 3] >= 30) {
      final a = oklab(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]);
      t = math.sqrt(math.pow((a.$1 - q.$1) * pl, 2) + math.pow(a.$2 - q.$2, 2) + math.pow(a.$3 - q.$3, 2));
    }
    if (t < tol) {
      v[i] = 1;
      p.add(i);
    } else {
      v[i] = 2;
      if (t < tol * 1.8) d[i * 4 + 3] = math.min(d[i * 4 + 3], ((t - tol * .8) / tol * 255).round().clamp(0, 255));
    }
  }

  for (var i = 0; i < n; i++) {
    pon(i); pon((n - 1) * n + i); pon(i * n); pon(i * n + n - 1);
  }
  while (p.isNotEmpty) {
    final i = p.removeLast(), x = i % n;
    d[i * 4 + 3] = 0;
    if (x > 0) pon(i - 1);
    if (x < n - 1) pon(i + 1);
    if (i >= n) pon(i - n);
    if (i < n * n - n) pon(i + n);
  }
  if (tol < .05) _orilla(d, v, n, c);
  // Restos sueltos: se queda con las piezas grandes.
  final g = Int32List(n * n), t = [0];
  for (var s = 0; s < n * n; s++) {
    if (g[s] != 0 || d[s * 4 + 3] < 40) continue;
    final id = t.length;
    var k = 0;
    g[s] = id;
    p.add(s);
    while (p.isNotEmpty) {
      final i = p.removeLast(), x = i % n;
      k++;
      for (final j in [x > 0 ? i - 1 : -1, x < n - 1 ? i + 1 : -1, i - n, i + n]) {
        if (j >= 0 && j < n * n && g[j] == 0 && d[j * 4 + 3] >= 40) { g[j] = id; p.add(j); }
      }
    }
    t.add(k);
  }
  final mx = t.reduce(math.max);
  for (var i = 0; i < n * n; i++) {
    if (g[i] != 0 ? t[g[i]] < mx * .02 : d[i * 4 + 3] < 40) d[i * 4 + 3] = 0;
  }
}

/// La orilla suavizada trae un poco del fondo: se separa para que no quede un borde claro.
void _orilla(Uint8List d, Uint8List v, int n, List<int> c) {
  final s = Uint8List.fromList(d);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      if (v[i] == 1 || s[i * 4 + 3] == 0) continue;
      var cerca = false, mejor = -1, lejos = 0.0;
      for (var b = -3; b <= 3; b++) {
        for (var a = -3; a <= 3; a++) {
          final p = x + a, q = y + b;
          if (p < 0 || q < 0 || p >= n || q >= n) continue;
          final j = q * n + p;
          if (v[j] == 1) { if (a.abs() <= 1 && b.abs() <= 1) cerca = true; continue; }
          final w = math.pow(s[j * 4] - c[0], 2) + math.pow(s[j * 4 + 1] - c[1], 2) + math.pow(s[j * 4 + 2] - c[2], 2).toDouble();
          if (w > lejos) { lejos = w; mejor = j; }
        }
      }
      if (!cerca || mejor < 0) continue;
      var e = 0.0;
      for (var k = 0; k < 3; k++) { e += (s[i * 4 + k] - c[k]) * (s[mejor * 4 + k] - c[k]); }
      final al = (e / lejos).clamp(0.0, 1.0);
      if (al > .97) continue;
      for (var k = 0; k < 3; k++) { d[i * 4 + k] = s[mejor * 4 + k]; }
      d[i * 4 + 3] = (al * 255).round();
    }
  }
}

class _G {
  _G(this.l);
  _V l;
  double n = 0;
  double a = 0, b = 0, c = 0;
  List<(_V, int, int, int)> p = [];
}

String _hex(int r, int g, int b) => '#${((r << 16) | (g << 8) | b).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Agrupa los puntos que quedan, junta los parecidos y ordena por presencia y fuerza.
List<(String, _V)> _colores(Uint8List d, int n) {
  final s = <(_V, int, int, int)>[], st = math.max(1, (n / 110).round());
  for (var y = 0; y < n; y += st) {
    for (var x = 0; x < n; x += st) {
      final k = (y * n + x) * 4;
      if (d[k + 3] >= 200) s.add((oklab(d[k], d[k + 1], d[k + 2]), d[k], d[k + 1], d[k + 2]));
    }
  }
  if (s.length < 30) return [];
  var c = <_V>[s[s.length >> 1].$1];
  while (c.length < 9) {
    var best = 0.0, bi = -1;
    for (var i = 0; i < s.length; i += 3) {
      final m = c.map((x) => _d(x, s[i].$1)).reduce(math.min);
      if (m > best) { best = m; bi = i; }
    }
    if (best < .05) break;
    c.add(s[bi].$1);
  }
  var g = <_G>[];
  for (var it = 0; it < 9; it++) {
    g = [for (final x in c) _G(x)];
    for (final q in s) {
      var b = 0, bd = 9.0;
      for (var i = 0; i < c.length; i++) {
        final e = _d(c[i], q.$1);
        if (e < bd) { bd = e; b = i; }
      }
      final y = g[b];
      y.n++; y.a += q.$1.$1; y.b += q.$1.$2; y.c += q.$1.$3;
      if (it == 8) y.p.add(q);
    }
    for (final y in g) {
      if (y.n > 0) y.l = (y.a / y.n, y.b / y.n, y.c / y.n);
    }
    c = [for (final y in g) y.l];
  }
  g = g.where((x) => x.n > 0).toList()..sort((a, b) => b.n.compareTo(a.n));
  final r = <_G>[];
  for (final x in g) {
    _G? y;
    for (final z in r) {
      if (_d(z.l, x.l) < .11 || (_h(z.l.$2, z.l.$3) > .07 && _h(x.l.$2, x.l.$3) > .05 && (math.atan2(z.l.$3, z.l.$2) - math.atan2(x.l.$3, x.l.$2)).abs() < .2 && (z.l.$1 - x.l.$1).abs() < .2)) { y = z; break; }
    }
    y == null ? r.add(x) : y.n += x.n;
  }
  final out = <(double, String, _V)>[];
  for (final x in r.where((x) => x.n / s.length > .025)) {
    x.p.sort((a, b) => _d(a.$1, x.l).compareTo(_d(b.$1, x.l)));
    final near = x.p.take(math.max(5, x.p.length ~/ 2)).toList(), cr = _h(x.l.$2, x.l.$3);
    final col = _hex(_med([for (final q in near) q.$2]), _med([for (final q in near) q.$3]), _med([for (final q in near) q.$4]));
    out.add((math.pow(x.n / s.length, .6) * (.3 + math.min(cr, .2) * 5), col, x.l));
  }
  out.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final x in out.take(5)) (x.$2, x.$3)];
}

class EncuadreLogo {
  const EncuadreLogo({this.z = 1, this.x = 0, this.y = 0, this.quita = true, this.foto = false});
  final double z, x, y;
  final bool quita, foto;
  EncuadreLogo con({double? z, double? x, double? y, bool? quita}) => EncuadreLogo(z: z ?? this.z, x: x ?? this.x, y: y ?? this.y, quita: quita ?? this.quita, foto: foto);
}

/// Lo que sale de las cuentas: puntos del logo, recorte, y colores ordenados.
class CuentaLogo {
  const CuentaLogo(this.puntos, this.puede, this.caja, this.colores, this.a, this.b);
  final Uint8List puntos;
  final bool puede;
  final (double, double, double)? caja;
  final List<String> colores;
  final String? a, b;
}

const ladoLogo = 384;

/// Puntos RGBA de 384 por 384 (y de 96 por 96 de la imagen entera, para reconocer el fondo de un archivo).
CuentaLogo calculaLogo((Uint8List, Uint8List?, bool, bool) o) {
  final (d, chica, foto, quita) = o;
  const n = ladoLogo;
  var bg = foto ? _fondo(d, n) : (chica == null ? null : _fondo(chica, 96));
  final puede = bg != null;
  if (bg != null && foto) bg = _luzB(d, bg);
  if (bg != null && quita) {
    _borra(d, n, bg, foto ? .1 : .032);
  } else if (foto) {
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        if (_h(i - n / 2 + .5, j - n / 2 + .5) > n / 2 - 1) d[(j * n + i) * 4 + 3] = 0;
      }
    }
  }
  var a = n, b = n, e = 0, h = 0;
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      if (d[(j * n + i) * 4 + 3] > 40) {
        if (i < a) a = i;
        if (i > e) e = i;
        if (j < b) b = j;
        if (j > h) h = j;
      }
    }
  }
  final l = math.max(e - a, h - b) + 5.0, pal = _colores(d, n);
  String? c1, c2;
  if (pal.isNotEmpty) {
    c1 = pal.first.$1;
    for (final x in pal.skip(1)) {
      if (_d(x.$2, pal.first.$2) > .16) { c2 = x.$1; break; }
    }
    c2 ??= luz(deHex(c1)) > .4 ? '#1B1D24' : '#F7F8FB';
  }
  for (var k = 0; k < d.length; k += 4) {
    final al = d[k + 3];
    for (var j = 0; j < 3; j++) {
      d[k + j] = d[k + j] * al ~/ 255;
    }
  }
  return CuentaLogo(d, puede, l > 40 ? ((a + e) / 2 - l / 2, (b + h) / 2 - l / 2, l) : null, [for (final x in pal) x.$1], c1, c2);
}

class LogoListo {
  const LogoListo(this.vista, this.fin, this.cuenta);
  final ui.Image vista;
  final Uint8List? fin;
  final CuentaLogo cuenta;
}

class ErrorLogo implements Exception {
  const ErrorLogo(this.s);
  final String s;
}

Future<ui.Image> abreLogo(Uint8List bytes) async {
  if (bytes.length > 15 * 1024 * 1024) throw const ErrorLogo('La imagen pesa más de 15 MB. Prueba con una más liviana.');
  try {
    final c = await ui.instantiateImageCodecWithSize(await ui.ImmutableBuffer.fromUint8List(bytes), getTargetSize: (w, h) {
      final k = math.min(1.0, 1600 / math.max(w, h));
      return ui.TargetImageSize(width: math.max(1, (w * k).round()), height: math.max(1, (h * k).round()));
    });
    return (await c.getNextFrame()).image;
  } catch (_) {
    throw const ErrorLogo('No pudimos abrir esa imagen. Prueba con PNG, JPG o WebP.');
  }
}

Future<Uint8List> _puntos(ui.Image im, int n, ui.Rect r) async {
  final g = ui.PictureRecorder();
  ui.Canvas(g).drawImageRect(im, ui.Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), r, ui.Paint()..filterQuality = ui.FilterQuality.medium);
  final p = g.endRecording(), q = await p.toImage(n, n), b = await q.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  p.dispose();
  q.dispose();
  return b!.buffer.asUint8List();
}

Future<LogoListo> armaLogo(ui.Image im, EncuadreLogo o) async {
  const n = ladoLogo;
  final w = im.width, h = im.height, e = (o.foto ? n / math.min(w, h) : n * .96 / math.max(w, h)) * o.z;
  final d = await _puntos(im, n, ui.Rect.fromLTWH(n / 2 - w * e / 2 + o.x * n, n / 2 - h * e / 2 + o.y * n, w * e, h * e));
  final chica = o.foto ? null : await _puntos(im, 96, const ui.Rect.fromLTWH(0, 0, 96, 96));
  final c = await compute(calculaLogo, (d, chica, o.foto, o.quita));
  final dec = await ui.ImageDescriptor.raw(await ui.ImmutableBuffer.fromUint8List(c.puntos), width: n, height: n, pixelFormat: ui.PixelFormat.rgba8888).instantiateCodec();
  final vista = (await dec.getNextFrame()).image;
  Uint8List? fin;
  if (c.caja case (final x, final y, final l)) {
    final g = ui.PictureRecorder();
    ui.Canvas(g).drawImageRect(vista, ui.Rect.fromLTWH(x, y, l, l), const ui.Rect.fromLTWH(0, 0, 320, 320), ui.Paint()..filterQuality = ui.FilterQuality.medium);
    final q = await g.endRecording().toImage(320, 320);
    fin = (await q.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }
  return LogoListo(vista, fin, c);
}
