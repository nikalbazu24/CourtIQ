import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'acceso.dart';
import 'datos.dart';
import 'figuras.dart';
import 'logo.dart';
import 'piezas.dart';
import 'tema.dart';

export 'inicio.dart' show PerfilPantalla;

/// Logo y mezcla de colores que se están armando.
class Marca {
  Marca({this.mez = Mezcla.base, this.logo});
  Mezcla mez;
  Uint8List? logo;
  bool cambioLogo = false;
}

class EditaLogo extends StatefulWidget {
  const EditaLogo({super.key, required this.m, required this.al});
  final Marca m;
  final VoidCallback al;
  @override
  State<EditaLogo> createState() => _EditaLogoE();
}

class _EditaLogoE extends State<EditaLogo> {
  ui.Image? im;
  EncuadreLogo o = const EncuadreLogo();
  LogoListo? r;
  List<String> pal = [];
  bool carga = false, segundo = false;
  int turno = 0;
  Offset? ini;
  EncuadreLogo? io;
  @override
  void dispose() { im?.dispose(); super.dispose(); }

  Future<void> _elige(ImageSource f) async {
    try {
      final x = await ImagePicker().pickImage(source: f, maxWidth: f == ImageSource.camera ? 1800 : null, maxHeight: f == ImageSource.camera ? 1800 : null, requestFullMetadata: false);
      if (x == null) return;
      setState(() => carga = true);
      final n = await abreLogo(await x.readAsBytes());
      im?.dispose();
      im = n;
      o = EncuadreLogo(foto: f == ImageSource.camera);
      await _arma(colores: true, nuevo: true);
    } on ErrorLogo catch (e) {
      if (mounted) avisa(context, e.s);
    } catch (e, s) {
      if (mounted) { Ses.lee(context).avisaError?.call(e, s); avisa(context, f == ImageSource.camera ? 'No pudimos abrir la cámara. Revisa el permiso o elige una imagen.' : 'No pudimos abrir esa imagen. Prueba con otra.'); }
    } finally { if (mounted) setState(() => carga = false); }
  }

  Future<void> _arma({bool colores = false, bool nuevo = false}) async {
    final t = ++turno, x = im;
    if (x == null) return;
    final l = await armaLogo(x, o);
    if (!mounted || t != turno) return;
    final k = l.cuenta;
    setState(() {
      r = l;
      if (l.fin != null) { widget.m.logo = l.fin; widget.m.cambioLogo = true; }
      if (colores) { pal = k.colores; if (k.a != null) widget.m.mez = widget.m.mez.con(a: k.a, b: k.b); }
    });
    widget.al();
    if (nuevo) avisa(context, l.fin == null ? 'La imagen quedó vacía. Prueba sin quitar el fondo' : pal.isEmpty ? 'Logo listo. Elige los colores abajo' : 'Encontramos ${pal.length == 1 ? '1 color' : '${pal.length} colores'} en tu logo');
  }

  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), m = widget.m, hay = m.logo != null, vivo = im != null;
    return Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Logo del club', style: texto(15, t.tinta, fuerte: true)),
      Text(hay ? 'Lo cambias cuando quieras. Solo el creador puede hacerlo.' : 'Súbelo y sacamos los colores del club desde ahí.', style: texto(13, t.medio)),
      if (hay || carga) Padding(padding: const EdgeInsets.only(top: 12), child: Center(child: LayoutBuilder(builder: (c, z) {
        final l = z.maxWidth.clamp(0.0, 230.0);
        return Semantics(label: vivo ? 'Logo. Arrastra para moverlo' : 'Logo del club', image: true, child: GestureDetector(
          onPanStart: vivo ? (d) { ini = d.localPosition; io = o; } : null,
          onPanUpdate: vivo ? (d) { final q = (d.localPosition - ini!) / l; o = io!.con(x: (io!.x + q.dx).clamp(-1, 1), y: (io!.y + q.dy).clamp(-1, 1)); _arma(); } : null,
          onPanEnd: vivo ? (_) => _arma(colores: true) : null,
          child: Container(width: l, height: l, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: t.suave, borderRadius: BorderRadius.circular(28)), child: carga && r == null
              ? Center(child: CircularProgressIndicator(color: t.anillo))
              : vivo && r != null ? RawImage(image: r!.vista, fit: BoxFit.contain) : Padding(padding: const EdgeInsets.all(14), child: Image.memory(m.logo!, fit: BoxFit.contain, gaplessPlayback: true))),
        ));
      }))),
      if (vivo) ...[
        Row(children: [Text('Tamaño', style: texto(13, t.tinta, fuerte: true)), Expanded(child: Slider(value: o.z, min: .5, max: 3, activeColor: t.acento, inactiveColor: t.pista, label: 'Tamaño', onChanged: (v) { setState(() => o = o.con(z: v)); _arma(); }, onChangeEnd: (_) => _arma(colores: true)))]),
        if (r?.cuenta.puede ?? false) Interruptor('Quitar el fondo', v: o.quita, al: (v) { o = o.con(quita: v); _arma(colores: true); }),
      ],
      if (pal.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('Colores de tu logo', style: texto(13, t.tinta, fuerte: true)),
        Text('Toca uno para ponerlo de ${segundo ? 'segundo' : 'principal'}', style: texto(13, t.medio)),
        Wrap(children: [for (final h in pal) PuntoColor(h, elegido: h == (segundo ? m.mez.b : m.mez.a), marca: h == m.mez.a ? '1' : h == m.mez.b ? '2' : '', al: () {
          final x = m.mez;
          setState(() => m.mez = h == (segundo ? x.a : x.b) ? x.con(a: x.b, b: x.a) : segundo ? x.con(b: h) : x.con(a: h));
          widget.al();
        })]),
        Pildora(segundo ? 'Elegir el principal' : 'Elegir el segundo', alto: 40, al: () => setState(() => segundo = !segundo)),
      ],
      const SizedBox(height: 12),
      Dobles(Pildora(hay ? 'Cambiar' : 'Elegir imagen', icono: 'photo', al: () => _elige(ImageSource.gallery)), Pildora('Sacar foto', icono: 'cam', al: () => _elige(ImageSource.camera))),
      if (hay) Padding(padding: const EdgeInsets.only(top: 7), child: Pildora('Quitar el logo', fondo: Colors.transparent, color: t.enlace, al: () async {
        if (!await confirma(c, '¿Quitar el logo?', 'Vuelve el escudo de la app. Los colores se quedan.', 'Quitar')) return;
        setState(() { im?.dispose(); im = null; r = null; pal = []; m.logo = null; m.cambioLogo = true; });
        widget.al();
      })),
    ]));
  }
}

class PuntoColor extends StatelessWidget {
  const PuntoColor(this.h, {super.key, required this.elegido, required this.al, this.marca = '', this.nombre});
  final String h, marca;
  final String? nombre;
  final bool elegido;
  final VoidCallback al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), k = deHex(h);
    return Toque(al: al, nombre: nombre ?? 'Color $h', elegido: elegido, child: Center(widthFactor: 1, heightFactor: 1, child: Container(
      width: 42, height: 42, padding: const EdgeInsets.all(4), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: elegido ? t.tinta : Colors.transparent, width: 2.5)),
      child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: k, shape: BoxShape.circle, border: Border.all(color: const Color(0x66788296))), child: Text(marca, style: texto(13, luz(k) > .32 ? tintaOscura : blanco, fuerte: true, alto: 1))),
    )));
  }
}

class EditaColores extends StatefulWidget {
  const EditaColores({super.key, required this.m, required this.al});
  final Marca m;
  final VoidCallback al;
  @override
  State<EditaColores> createState() => _EditaColoresE();
}

class _EditaColoresE extends State<EditaColores> {
  bool seg = false;
  void _pon(Mezcla x) { setState(() => widget.m.mez = x); widget.al(); }
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), m = widget.m.mez, cur = seg ? m.b : m.a, a = deHex(m.a), b = deHex(m.b);
    Widget dos(bool s, String n, String h) => Expanded(child: Toque(al: () => setState(() => seg = s), nombre: n, elegido: seg == s, child: Container(
      padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: seg == s ? t.boton : t.suave, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [Container(width: 30, height: 30, decoration: BoxDecoration(color: deHex(h), shape: BoxShape.circle, border: Border.all(color: const Color(0x66788296)))), const SizedBox(width: 9), Flexible(child: Text(n, style: texto(14, seg == s ? t.enBoton : t.tinta, fuerte: true)))]),
    )));
    BoxDecoration forma(String k) => switch (k) {
      'deg' => BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b], stops: const [.34, .68])),
      'mit' => BoxDecoration(gradient: LinearGradient(colors: [a, a, b, b], stops: const [0, .5, .5, 1])),
      'fra' => BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, a, b, b, a, a], stops: const [0, .38, .38, .62, .62, 1])),
      _ => BoxDecoration(color: a, border: Border.all(color: b, width: 6)),
    }.copyWith(borderRadius: BorderRadius.circular(16));
    return Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('Colores del club', style: texto(15, t.tinta, fuerte: true))), Pildora('Invertir', icono: 'cambio', alto: 38, al: () => _pon(m.con(a: m.b, b: m.a)))]),
      const SizedBox(height: 8),
      Row(children: [dos(false, 'Principal', m.a), const SizedBox(width: 7), dos(true, 'Segundo', m.b)]),
      const SizedBox(height: 8),
      Wrap(children: [for (final (n, h) in tintes) PuntoColor(h, nombre: n, elegido: cur == h, al: () => _pon(seg ? m.con(b: h) : m.con(a: h)))]),
      Semantics(label: 'Tono del color', child: SliderTheme(
        data: SliderThemeData(trackHeight: 16, trackShape: _Arcoiris(), thumbColor: deHex(cur), overlayColor: const Color(0x22000000)),
        child: Slider(value: tonoDe(deHex(cur)).toDouble(), max: 360, onChanged: (v) { final h = aHex(deTono(v)); _pon(seg ? m.con(b: h) : m.con(a: h)); }),
      )),
      Text('Cómo se mezclan', style: texto(13, t.tinta, fuerte: true)), const SizedBox(height: 6),
      Row(children: [for (final (k, n) in const [('deg', 'Degradado'), ('mit', 'Mitades'), ('fra', 'Franja'), ('rib', 'Ribete')])
        Expanded(child: Toque(al: () => _pon(m.con(k: k)), nombre: n, elegido: m.k == k, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Column(children: [
          Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: m.k == k ? t.tinta : Colors.transparent, width: 2.5)), child: Container(height: 44, decoration: forma(k))),
          const SizedBox(height: 3), FittedBox(child: Text(n, style: texto(13, t.tinta, fuerte: m.k == k))),
        ]))))]),
      const SizedBox(height: 10),
      Text(m.aviso, style: texto(13, t.medio)),
    ]));
  }
}

class _Arcoiris extends RoundedRectSliderTrackShape {
  @override
  void paint(PaintingContext context, Offset offset, {required RenderBox parentBox, required SliderThemeData sliderTheme, required Animation<double> enableAnimation, required TextDirection textDirection, required Offset thumbCenter, Offset? secondaryOffset, bool isDiscrete = false, bool isEnabled = false, double additionalActiveTrackHeight = 2}) {
    final r = getPreferredRect(parentBox: parentBox, offset: offset, sliderTheme: sliderTheme, isEnabled: isEnabled, isDiscrete: isDiscrete);
    context.canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..shader = LinearGradient(colors: [for (var i = 0; i <= 12; i++) deTono(i * 30.0)]).createShader(r));
  }
}

/// Muestra la pantalla con los colores que se están eligiendo.
class ConMarca extends StatelessWidget {
  const ConMarca({super.key, required this.m, required this.child});
  final Marca m;
  final WidgetBuilder child;
  @override
  Widget build(BuildContext c) => Tema(tono: Tono.de(m.mez, Tema.of(c).noche), child: Builder(builder: child));
}

class CrearClub extends StatefulWidget {
  const CrearClub({super.key});
  @override
  State<CrearClub> createState() => _CrearClubE();
}

class _CrearClubE extends State<CrearClub> with Espera {
  final n = TextEditingController(), m = Marca();
  List<String> eq = ['Adulto'];
  @override
  void dispose() { n.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => ConMarca(m: m, child: (c) => Pantalla(titulo_: 'Crea tu club', bajada: 'Vas a quedar como creador', hijos: [
    Anillo(n: 3, on: [n.text.trim().isNotEmpty, eq.isNotEmpty, m.logo != null].where((x) => x).length, logo: m.logo, l1: '${eq.length}', l2: eq.length == 1 ? 'equipo' : 'equipos', r1: 'Tú', r2: 'creador'),
    Campo('Nombre del club', ctl: n, ej: 'Por ejemplo, Halcones', max: 24, mayus: TextCapitalization.words, al: (_) => setState(() => mal = null)),
    EditaLogo(m: m, al: () => setState(() {})),
    EditaColores(m: m, al: () => setState(() {})),
    Opciones<String>('Equipos', [for (final e in equipos) (e, e)], si: eq.contains, al: (v) => setState(() { eq = eq.contains(v) ? (List.of(eq)..remove(v)) : [for (final e in equipos) if (e == v || eq.contains(e)) e]; mal = null; })),
    aviso,
    Boton('Crear club', icono: 'check', carga: carga, al: () {
      if (n.text.trim().isEmpty) return falla('Escribe el nombre del club.');
      if (eq.isEmpty) return falla('Elige al menos un equipo.');
      intenta(() => Ses.lee(context).creaClub(n.text.trim(), eq, m.mez, m.logo));
    }),
  ]));
}

class LogoYColores extends StatefulWidget {
  const LogoYColores({super.key});
  @override
  State<LogoYColores> createState() => _LogoYColoresE();
}

class _LogoYColoresE extends State<LogoYColores> with Espera {
  late final m = Marca(mez: Ses.lee(context).club!.mez, logo: Ses.lee(context).club!.logo);
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), cre = s.esCreador;
    return ConMarca(m: m, child: (c) => Pantalla(titulo_: cre ? 'Logo y colores' : 'Colores del club', bajada: cre ? 'El logo solo lo cambias tú, como creador' : 'El logo solo lo cambia el creador', hijos: [
      Anillo(logo: m.logo),
      if (cre) EditaLogo(m: m, al: () => setState(() {})),
      EditaColores(m: m, al: () => setState(() {})),
      aviso,
      Boton('Guardar', icono: 'check', carga: carga, al: () async {
        if (await intenta(() => cre && m.cambioLogo ? s.cambiaLogo(m.mez, m.logo) : s.cambiaColores(m.mez)) && c.mounted) { avisa(c, 'Todo el club lo ve así desde ahora'); Navigator.pop(c); }
      }),
    ]));
  }
}

/// Solicitudes, código QR y código escrito.
class AccesoClub extends StatefulWidget {
  const AccesoClub({super.key});
  @override
  State<AccesoClub> createState() => _AccesoClubE();
}

class _AccesoClubE extends State<AccesoClub> with Espera {
  bool escrito = false;
  String? de;
  DateTime? vence;
  final Set<String> enCurso = {};
  void _vence(Sesion s) {
    if (de == s.club!.cod) return;
    de = s.club!.cod;
    s.venceCodigo().then((v) { if (mounted) setState(() => vence = v); }, onError: (_) {});
  }

  Future<void> _hace(Solicitud x, Future<void> Function() f, String ok) async {
    if (!enCurso.add(x.id)) return;
    setState(() {});
    final bien = await intenta(f);
    if (mounted) { setState(() => enCurso.remove(x.id)); if (bien) avisa(context, ok); }
  }

  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), t = Tema.of(c), k = s.club;
    if (k == null) return const SizedBox();
    _vence(s);
    final dias = vence == null ? null : vence!.difference(s.ahora()).inHours / 24, venc = dias != null && dias <= 0;
    final cuando = dias == null ? '' : venc ? 'Este código venció. Cámbialo para invitar' : dias < 1 ? 'Vence hoy' : dias < 2 ? 'Vence mañana' : 'Vence en ${dias.ceil()} días';
    return Pantalla(titulo_: 'Entrar al club', bajada: s.esCreador ? 'Tú aceptas a cada persona' : 'El creador acepta a cada persona', hijos: [
      if (s.esCreador && s.solicitudes.isNotEmpty) const Encabezado('Quieren entrar'),
      if (s.esCreador) for (final x in s.solicitudes) Tarjeta(child: Column(children: [
        Row(children: [
          Container(width: 43, height: 43, alignment: Alignment.center, decoration: BoxDecoration(color: t.acento, shape: BoxShape.circle), child: Text(x.sigla, style: texto(16, blanco, fuerte: true, alto: 1))), const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.n, style: texto(15, t.tinta, fuerte: true)), Text('${x.detalle}. Va a ${x.equipo}', style: texto(13, t.medio))])),
        ]),
        const SizedBox(height: 11),
        Dobles(
          Pildora('Rechazar', al: enCurso.contains(x.id) ? null : () async { if (await confirma(c, '¿Rechazar a ${x.n}?', 'No entra al club. Puede volver a pedirlo con un código vigente.', 'Rechazar')) await _hace(x, () => s.rechaza(x), 'Rechazada'); }),
          Pildora('Aceptar', fondo: t.acento, color: blanco, al: enCurso.contains(x.id) ? null : () => _hace(x, () => s.acepta(x), '${x.n} ya es del club')),
        ),
      ])),
      aviso,
      Segmento<bool>(const [(false, 'Código QR'), (true, 'Código escrito')], v: escrito, al: (v) => setState(() => escrito = v)),
      Tarjeta(relleno: const EdgeInsets.all(18), child: Column(children: [
        if (!escrito) Semantics(label: 'Código QR de acceso', image: true, child: Container(margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: blanco, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0x40788296))),
          child: Opacity(opacity: venc ? .18 : 1, child: QrImageView(data: 'courtiq://unirse/${k.cod}', size: 166, padding: EdgeInsets.zero, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: tintaOscura), dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: tintaOscura))))),
        Text('Entran a ${k.n}', textAlign: TextAlign.center, style: texto(13, t.medio)),
        FittedBox(child: SelectableText(Sesion.conGuion(k.cod), style: titulo(escrito ? 38 : 26, venc ? t.medio : t.tinta).copyWith(letterSpacing: 2))),
        if (cuando.isNotEmpty) Text(cuando, textAlign: TextAlign.center, style: texto(13, venc ? t.tinta : t.medio, fuerte: venc)),
      ])),
      Row(children: [
        if (s.esCreador) ...[Expanded(child: Pildora('Cambiar código', fondo: t.tarjeta, al: () async {
          if (!venc && !await confirma(c, '¿Cambiar el código?', 'El actual deja de servir. Quienes ya pidieron entrar siguen en la lista.', 'Cambiar')) return;
          if (await intenta(s.renuevaCodigo) && c.mounted) avisa(c, 'Listo, el código anterior ya no sirve');
        })), const SizedBox(width: 7)],
        Expanded(child: Pildora('Compartir', fondo: venc ? t.pista : t.acento, color: venc ? t.tinta : blanco, al: venc ? null : () => SharePlus.instance.share(ShareParams(text: 'Te invito a ${k.n} en CourtIQ. Abre la app, toca "Tengo un código" y escribe ${Sesion.conGuion(k.cod)}')))),
      ]),
      const Parrafo('El código solo sirve para pedir entrar. No muestra nada del club.'),
    ]);
  }
}

/// Horario de prácticas: cada día con su hora y duración.
class EditaHorario extends StatefulWidget {
  const EditaHorario({super.key, this.eq});
  final String? eq;
  @override
  State<EditaHorario> createState() => _EditaHorarioE();
}

class _EditaHorarioE extends State<EditaHorario> with Espera {
  late String eq = widget.eq ?? Ses.lee(context).club!.eq.first;
  late Horario h;
  int sel = 0;
  final lug = TextEditingController();
  @override
  void initState() { super.initState(); _lee(); }
  @override
  void dispose() { lug.dispose(); super.dispose(); }
  void _lee() {
    final s = Ses.lee(context);
    h = s.horarios[eq] ?? Horario(desde: s.ahora());
    sel = h.dias.keys.isEmpty ? 0 : (h.dias.keys.toList()..sort()).first;
    lug.text = h.lug;
  }

  void _dia(int hh, int d) => setState(() => h = h.con(dias: {...h.dias, sel: ((hh + 1440) % 1440, d.clamp(30, 240))}));
  String _dur(int m) => m < 60 ? '$m min' : '${m ~/ 60} h${m % 60 == 0 ? '' : ' ${m % 60}'}';

  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), t = Tema.of(c), x = h.dias[sel], k = s.club;
    if (k == null) return const SizedBox();
    Widget rueda(String n, String v, VoidCallback menos, VoidCallback mas) => Expanded(child: Semantics(label: '$n, $v', container: true, child: Column(children: [
      BotonRedondo('mas', nombre: 'Más $n', fondo: t.suave, al: mas),
      FittedBox(child: Text(v, style: titulo(26, t.tinta))), Text(n, style: texto(13, t.medio)),
      Toque(al: menos, nombre: 'Menos $n', child: Center(widthFactor: 1, heightFactor: 1, child: Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: t.suave, shape: BoxShape.circle), child: Container(width: 14, height: 2.4, color: t.tinta)))),
    ])));
    return Pantalla(titulo_: 'Prácticas', bajada: 'Cada día puede tener su hora', hijos: [
      if (k.eq.length > 1) Opciones<String>('Equipo', [for (final e in k.eq) (e, e)], si: (v) => v == eq, al: (v) => setState(() { eq = v; _lee(); })),
      Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Días', style: texto(15, t.tinta, fuerte: true)), const SizedBox(height: 8),
        Row(children: [for (var i = 0; i < 7; i++) Expanded(child: Toque(min: 0, nombre: '${diaN(i)}${h.dias[i] == null ? '' : ', ${horaT(h.dias[i]!.$1)}'}', elegido: h.dias[i] != null, al: () => setState(() { if (h.dias[i] == null) h = h.con(dias: {...h.dias, i: x ?? (1230, 90)}); sel = i; }),
          child: Container(height: 52, margin: const EdgeInsets.all(1.5), padding: const EdgeInsets.all(1.5), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: sel == i ? t.tinta : Colors.transparent, width: 2)),
            child: Container(alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: h.dias[i] != null ? t.acento : t.suave, borderRadius: BorderRadius.circular(17)), child: FittedBox(child: Column(children: [
              Text('LMXJVSD'[i], style: texto(14, h.dias[i] != null ? blanco : t.tinta, fuerte: true, alto: 1.2)),
              if (h.dias[i] != null) Text(horaT(h.dias[i]!.$1), style: texto(11, blanco, fuerte: true, alto: 1.1)),
            ]))))))]),
        if (x != null) ...[
          const SizedBox(height: 14),
          Row(children: [Expanded(child: Text(mayus(diaN(sel)), style: texto(15, t.tinta, fuerte: true))), Text('${horaT(x.$1)} a ${horaT(x.$1 + x.$2)}', style: texto(14, t.medio))]),
          const SizedBox(height: 6),
          Row(children: [
            rueda('hora', dosC(x.$1 ~/ 60), () => _dia(x.$1 - 60, x.$2), () => _dia(x.$1 + 60, x.$2)),
            rueda('minutos', dosC(x.$1 % 60), () => _dia(x.$1 ~/ 60 * 60 + (x.$1 % 60 + 55) % 60, x.$2), () => _dia(x.$1 ~/ 60 * 60 + (x.$1 % 60 + 5) % 60, x.$2)),
            rueda('duración', _dur(x.$2), () => _dia(x.$1, x.$2 - 15), () => _dia(x.$1, x.$2 + 15)),
          ]),
          if (h.dias.length > 1) Padding(padding: const EdgeInsets.only(top: 10), child: Dobles(
            Pildora('Quitar ${diaN(sel)}', al: () => setState(() { final d = Map.of(h.dias)..remove(sel); h = h.con(dias: d); sel = (d.keys.toList()..sort()).first; })),
            Pildora('Igual todos', al: () { setState(() => h = h.con(dias: {for (final e in h.dias.keys) e: x})); avisa(c, 'Todos los días a las ${horaT(x.$1)}'); }),
          )),
        ],
      ])),
      Opciones<String>('Se repite', const [('semana', 'Cada semana'), ('dos', 'Cada 2 semanas'), ('una', 'Una sola vez')], si: (v) => v == h.rep, al: (v) => setState(() => h = h.con(rep: v))),
      Campo('Lugar', ctl: lug, ej: 'Gimnasio, cancha o dirección', max: 40, mayus: TextCapitalization.sentences, sigue: TextInputAction.done),
      aviso,
      Boton('Guardar horario', icono: 'check', carga: carga, al: () async {
        final n = Horario(dias: h.dias, rep: h.rep, lug: lug.text.trim(), desde: s.horarios[eq]?.rep == h.rep && h.rep != 'una' ? h.desde : s.ahora());
        if (await intenta(() => s.guardaHorario(eq, n)) && c.mounted) { avisa(c, '${n.resumen}. Horario guardado'); Navigator.pop(c); }
      }),
      if (s.horarios.containsKey(eq)) Pildora('Borrar este horario', fondo: Colors.transparent, color: t.enlace, al: () async {
        if (!await confirma(c, '¿Borrar el horario?', 'El equipo $eq deja de ver estas prácticas.', 'Borrar')) return;
        if (await intenta(() => s.borraHorario(eq)) && c.mounted) { avisa(c, 'Horario borrado'); Navigator.pop(c); }
      }),
    ]);
  }
}

/// Permisos de cada persona. Solo los da el creador.
class Permisos extends StatelessWidget {
  const Permisos({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), yo = s.cuenta?.uid, l = s.miembros.where((m) => m.id != yo).toList();
    return Pantalla(titulo_: 'Permisos', bajada: 'Solo tú, como creador, los das', hijos: [
      Anillo(n: 3, on: l.where((m) => m.k.isNotEmpty).length.clamp(0, 3), fig: 'llave', l1: '${l.where((m) => m.k.isNotEmpty).length}', l2: 'con permisos', r1: '${l.length}', r2: l.length == 1 ? 'persona' : 'personas'),
      if (l.isEmpty) const Aviso('Todavía no hay nadie más en el club. Invita a tu equipo y después decides qué se le abre a cada uno.'),
      if (l.isNotEmpty) Filas([for (final m in l) Fila(m.n, numero: m.sigla, fuerte: m.k.isNotEmpty, s: m.k.isEmpty ? 'Sin permisos' : [for (final x in llaves) if (m.k.contains(x.$1)) x.$2].join(', '), al: () => abre(c, PermisosDe(m)))]),
      const Parrafo('Cada persona sigue siendo jugador, entrenador o apoderado. El permiso solo le abre el apartado que elijas.'),
    ]);
  }
}

class PermisosDe extends StatefulWidget {
  const PermisosDe(this.m, {super.key});
  final Miembro m;
  @override
  State<PermisosDe> createState() => _PermisosDeE();
}

class _PermisosDeE extends State<PermisosDe> with Espera {
  late final k = {...widget.m.k}, eq = {...widget.m.eq};
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), m = widget.m, t = Tema.of(c);
    return Pantalla(titulo_: m.n, bajada: m.detalle, hijos: [
      const Encabezado('Qué se le abre'),
      Tarjeta(relleno: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Column(children: [for (final x in llaves) Interruptor(x.$2, pie: x.$4, v: k.contains(x.$1), al: (v) => setState(() => v ? k.add(x.$1) : k.remove(x.$1)))])),
      if ((s.club?.eq.length ?? 0) > 1) Opciones<String>('Equipos', [for (final e in s.club!.eq) (e, e)], si: eq.contains, al: (v) => setState(() => eq.contains(v) ? eq.remove(v) : eq.add(v))),
      aviso,
      Boton('Guardar', icono: 'check', carga: carga, al: () async {
        if (eq.isEmpty) return falla('Elige al menos un equipo.');
        if (await intenta(() => s.cambiaMiembro(m, k.toList(), eq.toList())) && c.mounted) { avisa(c, 'Listo, ya le aparece a ${m.n}'); Navigator.pop(c); }
      }),
      Pildora('Sacar del club', fondo: Colors.transparent, color: t.enlace, al: () async {
        if (!await confirma(c, '¿Sacar a ${m.n}?', 'Deja de ver el club de inmediato. Puede volver a pedir entrar con un código.', 'Sacar')) return;
        if (await intenta(() => s.quitaMiembro(m)) && c.mounted) { avisa(c, '${m.n} ya no está en el club'); Navigator.pop(c); }
      }),
    ]);
  }
}
