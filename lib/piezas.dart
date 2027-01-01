import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'figuras.dart';
import 'tema.dart';

/// Lo que se puede presionar: baja a 96% al tocarlo y siempre mide al menos 48.
class Toque extends StatefulWidget {
  const Toque({super.key, required this.al, required this.child, this.nombre, this.elegido, this.min = 48});
  final VoidCallback? al;
  final Widget child;
  final String? nombre;
  final bool? elegido;
  final double min;
  @override
  State<Toque> createState() => _ToqueE();
}

class _ToqueE extends State<Toque> {
  bool aba = false, foco = false;
  void _f(bool v) { if (mounted && widget.al != null) setState(() => aba = v); }
  @override
  Widget build(BuildContext c) => Semantics(
        button: true, enabled: widget.al != null, selected: widget.elegido, label: widget.nombre, excludeSemantics: widget.nombre != null, onTap: widget.al,
        child: FocusableActionDetector(
          enabled: widget.al != null,
          onShowFocusHighlight: (v) => setState(() => foco = v),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.al?.call(); return null; })},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque, onTap: widget.al, onTapDown: (_) => _f(true), onTapUp: (_) => _f(false), onTapCancel: () => _f(false),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: widget.min, minHeight: widget.min),
              child: AnimatedScale(
                scale: aba && !quieto(c) ? .96 : 1, duration: const Duration(milliseconds: 160), curve: salida,
                child: foco ? DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border.all(color: Tema.of(c).anillo, width: 3), borderRadius: BorderRadius.circular(28)), child: widget.child) : widget.child,
              ),
            ),
          ),
        ),
      );
}

class BotonRedondo extends StatelessWidget {
  const BotonRedondo(this.icono, {super.key, required this.al, required this.nombre, this.fondo});
  final String icono, nombre;
  final VoidCallback al;
  final Color? fondo;
  @override
  Widget build(BuildContext c) => Toque(al: al, nombre: nombre, child: Center(widthFactor: 1, heightFactor: 1, child: Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: fondo ?? Tema.of(c).tarjeta, shape: BoxShape.circle), child: Icono(icono, tam: 20))));
}

/// Pantalla de detalle: título, volver y bloques que suben uno tras otro.
class Pantalla extends StatelessWidget {
  const Pantalla({super.key, required this.titulo_, this.bajada, required this.hijos, this.accion, this.raiz = false, this.fin});
  final String titulo_;
  final String? bajada;
  final List<Widget?> hijos;
  final Widget? accion, fin;
  final bool raiz;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), h = hijos.whereType<Widget>().toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(value: barras(t.noche), child: Scaffold(
      backgroundColor: t.fondo,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16, 10, 16, (raiz ? 110 : 28) + MediaQuery.paddingOf(c).bottom),
              children: [
                Row(children: [
                  if (!raiz && Navigator.canPop(c)) ...[BotonRedondo('back', al: () => Navigator.maybePop(c), nombre: 'Volver'), const SizedBox(width: 8)],
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text(titulo_, style: titulo(raiz ? 25 : 22, t.tinta))),
                    if (bajada != null) Text(bajada!, style: texto(13, t.medio, alto: 1.3)),
                  ])),
                  ?accion,
                ]),
                const SizedBox(height: 12),
                for (var i = 0; i < h.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: Entra(i: i, child: h[i])),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: fin,
    ));
  }
}

class Entra extends StatefulWidget {
  const Entra({super.key, required this.i, required this.child});
  final int i;
  final Widget child;
  @override
  State<Entra> createState() => _EntraE();
}

class _EntraE extends State<Entra> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: Duration(milliseconds: 360 + 36 * widget.i.clamp(0, 7)));
  bool ya = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!ya) { ya = true; quieto(context) ? a.value = 1 : a.forward(); }
  }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final d = 36 * widget.i.clamp(0, 7), v = CurvedAnimation(parent: a, curve: Interval(d / (360 + d), 1, curve: salida));
    return AnimatedBuilder(animation: v, child: widget.child, builder: (_, h) => Opacity(opacity: v.value.clamp(0, 1), child: Transform.translate(offset: Offset(0, 14 * (1 - v.value)), child: h)));
  }
}

class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.relleno = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets relleno;
  @override
  Widget build(BuildContext c) => Container(width: double.infinity, padding: relleno, decoration: BoxDecoration(color: Tema.of(c).tarjeta, borderRadius: BorderRadius.circular(24)), child: child);
}

class Encabezado extends StatelessWidget {
  const Encabezado(this.s, {super.key});
  final String s;
  @override
  Widget build(BuildContext c) => Padding(padding: const EdgeInsets.fromLTRB(4, 6, 4, 0), child: Semantics(header: true, child: Text(s, style: texto(16, Tema.of(c).tinta, fuerte: true))));
}

class Parrafo extends StatelessWidget {
  const Parrafo(this.s, {super.key});
  final String s;
  @override
  Widget build(BuildContext c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(s, style: texto(13, Tema.of(c).medio)));
}

class Boton extends StatelessWidget {
  const Boton(this.s, {super.key, required this.al, this.icono = 'next', this.segundo = false, this.carga = false, this.apagado = false, this.marca});
  final String s, icono;
  final VoidCallback al;
  final bool segundo, carga, apagado;
  final Widget? marca;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), f = apagado ? t.pista : segundo ? t.tarjeta : t.acento, e = segundo || apagado ? t.tinta : blanco;
    return Toque(
      al: carga ? null : al, nombre: s,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56), padding: const EdgeInsets.fromLTRB(22, 7, 7, 7), decoration: BoxDecoration(color: f, borderRadius: BorderRadius.circular(28)),
        child: Row(children: [
          if (marca != null) ...[marca!, const SizedBox(width: 10)],
          Expanded(child: Text(s, style: texto(16, e, fuerte: true, alto: 1.2))),
          Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: segundo ? t.suave : blanco, shape: BoxShape.circle),
              child: carga ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.6, color: segundo ? t.tinta : tintaOscura)) : Icono(icono, color: segundo ? t.tinta : tintaOscura, grosor: 2.4)),
        ]),
      ),
    );
  }
}

class Pildora extends StatelessWidget {
  const Pildora(this.s, {super.key, required this.al, this.fondo, this.color, this.icono, this.alto = 48});
  final String s;
  final String? icono;
  final VoidCallback? al;
  final Color? fondo, color;
  final double alto;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), k = color ?? t.tinta;
    return Toque(al: al, nombre: s, child: Container(
      constraints: BoxConstraints(minHeight: alto), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), alignment: Alignment.center, decoration: BoxDecoration(color: fondo ?? t.suave, borderRadius: BorderRadius.circular(26)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (icono != null) ...[Icono(icono!, tam: 18, color: k), const SizedBox(width: 7)], Flexible(child: Text(s, textAlign: TextAlign.center, style: texto(14, k, fuerte: true, alto: 1.2)))]),
    ));
  }
}

class Dobles extends StatelessWidget {
  const Dobles(this.a, this.b, {super.key});
  final Widget a, b;
  @override
  Widget build(BuildContext c) => Row(children: [Expanded(child: a), const SizedBox(width: 7), Expanded(child: b)]);
}

class Campo extends StatefulWidget {
  const Campo(this.s, {super.key, required this.ctl, this.ej = '', this.tipo, this.clave = false, this.max = 90, this.filtro, this.al, this.auto, this.mayus = TextCapitalization.none, this.sigue = TextInputAction.next});
  final String s, ej;
  final TextEditingController ctl;
  final TextInputType? tipo;
  final bool clave;
  final int max;
  final List<TextInputFormatter>? filtro;
  final ValueChanged<String>? al;
  final Iterable<String>? auto;
  final TextCapitalization mayus;
  final TextInputAction sigue;
  @override
  State<Campo> createState() => _CampoE();
}

class _CampoE extends State<Campo> {
  bool ver = false;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), w = widget;
    return Tarjeta(
      relleno: const EdgeInsets.fromLTRB(18, 13, 12, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ExcludeSemantics(child: Text(w.s, style: texto(13, t.tinta, fuerte: true))),
        Row(children: [
          Expanded(child: Semantics(label: w.s, child: TextField(
            controller: w.ctl, keyboardType: w.tipo, obscureText: w.clave && !ver, autocorrect: !w.clave, enableSuggestions: !w.clave, autofillHints: w.auto, onChanged: w.al, textCapitalization: w.mayus, textInputAction: w.sigue,
            inputFormatters: [LengthLimitingTextInputFormatter(w.max), ...?w.filtro], style: texto(15, t.tinta), cursorColor: t.anillo,
            decoration: InputDecoration(border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 12), hintText: w.ej, hintStyle: texto(15, t.medio)),
          ))),
          if (w.clave) Pildora(ver ? 'Ocultar' : 'Ver', alto: 36, al: () => setState(() => ver = !ver)),
        ]),
      ]),
    );
  }
}

class Opciones<T> extends StatelessWidget {
  const Opciones(this.s, this.ops, {super.key, required this.si, required this.al});
  final String s;
  final List<(T, String)> ops;
  final bool Function(T) si;
  final ValueChanged<T> al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (s.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(s, style: texto(14, t.tinta, fuerte: true))),
      Wrap(spacing: 7, children: [
        for (final (v, n) in ops)
          Toque(al: () => al(v), nombre: n, elegido: si(v), child: Center(widthFactor: 1, heightFactor: 1, child: AnimatedContainer(
            duration: const Duration(milliseconds: 200), constraints: const BoxConstraints(minHeight: 41), padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10), decoration: BoxDecoration(color: si(v) ? t.boton : t.suave, borderRadius: BorderRadius.circular(21)),
            child: Text(n, style: texto(14, si(v) ? t.enBoton : t.tinta, fuerte: true, alto: 1.2)),
          ))),
      ]),
    ]));
  }
}

class Segmento<T> extends StatelessWidget {
  const Segmento(this.ops, {super.key, required this.v, required this.al});
  final List<(T, String)> ops;
  final T v;
  final ValueChanged<T> al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: t.tarjeta, borderRadius: BorderRadius.circular(28)), child: Row(children: [
      for (final (k, n) in ops)
        Expanded(child: Toque(al: () => al(k), nombre: n, elegido: k == v, child: AnimatedContainer(
          duration: const Duration(milliseconds: 220), curve: salida, constraints: const BoxConstraints(minHeight: 42), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8), alignment: Alignment.center, decoration: BoxDecoration(color: k == v ? t.boton : t.boton.withValues(alpha: 0), borderRadius: BorderRadius.circular(24)),
          child: Text(n, textAlign: TextAlign.center, style: texto(14, k == v ? t.enBoton : t.tinta, fuerte: true, alto: 1.2)),
        ))),
    ]));
  }
}

class Fila {
  const Fila(this.t, {this.s, this.icono, this.numero, this.valor, this.al, this.fuerte = false, this.fin});
  final String t;
  final String? s, icono, numero, valor;
  final VoidCallback? al;
  final bool fuerte;
  final Widget? fin;
}

class Filas extends StatelessWidget {
  const Filas(this.l, {super.key});
  final List<Fila?> l;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), v = l.whereType<Fila>().toList();
    return Tarjeta(relleno: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), child: Column(children: [
      for (var i = 0; i < v.length; i++) ...[
        if (i > 0) Container(height: 1, color: t.suave),
        Builder(builder: (c) {
          final f = v[i];
          final r = ConstrainedBox(constraints: const BoxConstraints(minHeight: 60), child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Row(children: [
            if (f.icono != null || f.numero != null) ...[
              Container(width: 41, height: 41, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: f.fuerte ? t.acento : t.suave),
                  child: f.numero != null ? Text(f.numero!, style: texto(15, f.fuerte ? blanco : t.tinta, fuerte: true, alto: 1)) : Icono(f.icono!, tam: 19, color: f.fuerte ? blanco : t.tinta)),
              const SizedBox(width: 12),
            ],
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.t, style: texto(14, t.tinta, fuerte: true, alto: 1.25)), if (f.s != null) Text(f.s!, style: texto(13, t.medio, alto: 1.3))])),
            if (f.valor != null) Padding(padding: const EdgeInsets.only(left: 8), child: Text(f.valor!, style: texto(14, t.tinta, fuerte: true))),
            ?f.fin,
            if (f.al != null && f.fin == null) Padding(padding: const EdgeInsets.only(left: 6), child: Icono('next', tam: 18, color: t.tinta)),
          ])));
          return f.al == null ? r : Toque(al: f.al, child: r);
        }),
      ],
    ]));
  }
}

class Aviso extends StatelessWidget {
  const Aviso(this.s, {super.key, this.accion, this.al});
  final String s;
  final String? accion;
  final VoidCallback? al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Semantics(liveRegion: true, child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12), decoration: BoxDecoration(gradient: t.aviso, borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        ClipOval(child: Image.asset('assets/dibujos/logo.png', width: 36, height: 36)), const SizedBox(width: 11),
        Expanded(child: Text(s, style: texto(14, t.tinta, alto: 1.3))),
        if (accion != null) Padding(padding: const EdgeInsets.only(left: 8), child: Pildora(accion!, al: al, fondo: t.boton, color: t.enBoton, alto: 41)),
      ]),
    ));
  }
}

class Interruptor extends StatelessWidget {
  const Interruptor(this.s, {super.key, this.pie, required this.v, required this.al});
  final String s;
  final String? pie;
  final bool v;
  final ValueChanged<bool>? al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Semantics(toggled: v, label: s, hint: pie, excludeSemantics: true, onTap: al == null ? null : () => al!(!v), child: GestureDetector(
      behavior: HitTestBehavior.opaque, onTap: al == null ? null : () => al!(!v),
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 60), child: Row(children: [
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s, style: texto(14, t.tinta, fuerte: true, alto: 1.25)), if (pie != null) Text(pie!, style: texto(13, t.medio, alto: 1.3))])),
        const SizedBox(width: 12),
        AnimatedContainer(duration: const Duration(milliseconds: 200), width: 46, height: 28, padding: const EdgeInsets.all(3), alignment: v ? Alignment.centerRight : Alignment.centerLeft, decoration: BoxDecoration(color: v ? t.acento : t.apagado, borderRadius: BorderRadius.circular(14)),
            child: Container(width: 22, height: 22, decoration: const BoxDecoration(color: blanco, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 1))]))),
      ])),
    ));
  }
}

class Mosaico extends StatelessWidget {
  const Mosaico(this.t_, this.s, this.icono, this.al, {super.key, this.fuerte = false});
  final String t_, s, icono;
  final VoidCallback al;
  final bool fuerte;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Toque(al: al, child: Container(
      constraints: const BoxConstraints(minHeight: 122), padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: t.tarjeta, gradient: fuerte ? t.aviso : null, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 41, height: 41, alignment: Alignment.center, decoration: BoxDecoration(color: fuerte ? t.acento : t.suave, shape: BoxShape.circle), child: Icono(icono, color: fuerte ? blanco : t.tinta)),
        const SizedBox(height: 12), Text(t_, style: texto(15, t.tinta, fuerte: true, alto: 1.2)), Text(s, style: texto(13, fuerte ? t.tinta : t.medio, alto: 1.3)),
      ]),
    ));
  }
}

class Mosaicos extends StatelessWidget {
  const Mosaicos(this.l, {super.key});
  final List<Mosaico?> l;
  @override
  Widget build(BuildContext c) {
    final v = l.whereType<Mosaico>().toList();
    return Column(children: [
      for (var i = 0; i < v.length; i += 2)
        Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 9), child: i + 1 < v.length
            ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: v[i]), const SizedBox(width: 9), Expanded(child: v[i + 1])]))
            : SizedBox(width: double.infinity, child: v[i])),
    ]);
  }
}

/// Aviso corto que aparece sobre la barra.
OverlayEntry? _aviso;
void avisa(BuildContext c, String s, {OverlayState? en}) {
  _aviso?.remove();
  final t = Tema.of(c), red = quieto(c);
  late final OverlayEntry e;
  e = OverlayEntry(builder: (c) => Positioned(
    left: 16, right: 16, bottom: 92 + MediaQuery.viewInsetsOf(c).bottom + MediaQuery.paddingOf(c).bottom,
    child: IgnorePointer(child: Center(child: TweenAnimationBuilder<double>(
      tween: Tween(begin: red ? 1 : 0, end: 1), duration: const Duration(milliseconds: 280), curve: salida,
      builder: (_, v, h) => Opacity(opacity: v.clamp(0, 1), child: Transform.translate(offset: Offset(0, 19 * (1 - v)), child: h)),
      child: Semantics(liveRegion: true, child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), decoration: BoxDecoration(color: t.boton, borderRadius: BorderRadius.circular(26)),
          child: Text(s, textAlign: TextAlign.center, style: texto(14, t.enBoton, fuerte: true, alto: 1.3).copyWith(decoration: TextDecoration.none)))),
    ))),
  ));
  (en ?? Overlay.of(c, rootOverlay: true)).insert(e);
  _aviso = e;
  Future.delayed(const Duration(milliseconds: 2800), () { if (_aviso == e) { e.remove(); _aviso = null; } });
}

/// Hoja que sube desde abajo. Devuelve el índice de la acción elegida.
Future<int?> hoja(BuildContext c, String t_, String s, List<String> acciones, {Widget? arriba}) {
  final t = Tema.of(c), ios = Theme.of(c).platform == TargetPlatform.iOS;
  return showModalBottomSheet<int>(
    context: c, backgroundColor: t.fondo, isScrollControlled: true, barrierColor: const Color(0x85000000),
    sheetAnimationStyle: AnimationStyle(duration: Duration(milliseconds: quieto(c) ? 0 : 340), reverseDuration: Duration(milliseconds: quieto(c) ? 0 : 200), curve: salida, reverseCurve: cierre),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(ios ? 32 : 24))),
    builder: (x) => Tema(tono: t, child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 18), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 34, height: 4, decoration: BoxDecoration(color: t.apagado, borderRadius: BorderRadius.circular(2))), const SizedBox(height: 18),
      if (arriba != null) ...[arriba, const SizedBox(height: 12)],
      Semantics(header: true, child: Text(t_, textAlign: TextAlign.center, style: titulo(21, t.tinta))), const SizedBox(height: 7),
      if (s.isNotEmpty) Text(s, textAlign: TextAlign.center, style: texto(14, t.medio)), const SizedBox(height: 18),
      for (var i = acciones.length - 1; i >= 0; i--)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: SizedBox(width: double.infinity, child: Pildora(acciones[i], alto: 52, al: () => Navigator.pop(x, i), fondo: i == acciones.length - 1 ? t.acento : t.tarjeta, color: i == acciones.length - 1 ? blanco : t.tinta))),
    ])))),
  );
}

Future<bool> confirma(BuildContext c, String t, String s, String si, {String no = 'Volver'}) async => await hoja(c, t, s, [no, si]) == 1;

/// Abre un detalle con la transición de cada sistema.
Future<T?> abre<T>(BuildContext c, Widget w) => Navigator.of(c).push<T>(PageRouteBuilder<T>(
      settings: RouteSettings(name: w.runtimeType.toString()),
      transitionDuration: Duration(milliseconds: quieto(c) ? 0 : 300), reverseTransitionDuration: Duration(milliseconds: quieto(c) ? 0 : 260),
      pageBuilder: (_, _, _) => w,
      transitionsBuilder: (x, a, b, h) {
        final e = CurvedAnimation(parent: a, curve: salida, reverseCurve: salida.flipped);
        final mueve = Theme.of(x).platform == TargetPlatform.iOS
            ? SlideTransition(position: Tween(begin: const Offset(.12, 0), end: Offset.zero).animate(e), child: h)
            : ScaleTransition(scale: Tween(begin: .93, end: 1.0).animate(e), child: h);
        return FadeTransition(opacity: e, child: mueve);
      },
    ));
