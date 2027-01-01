import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'acceso.dart';
import 'club.dart';
import 'datos.dart';
import 'figuras.dart';
import 'piezas.dart';
import 'tema.dart';
import 'version.dart';

/// El club por dentro: Inicio, Equipo, Gestión (si te la abrieron) y Perfil.
class Casa extends StatefulWidget {
  const Casa({super.key});
  @override
  State<Casa> createState() => _CasaE();
}

class _CasaE extends State<Casa> with WidgetsBindingObserver {
  String en = 'inicio';
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.resumed) Ses.lee(context).refresca(); }

  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), t = Tema.of(c), ns = s.solicitudes.length;
    final l = [('inicio', 'Inicio', 'home'), ('equipo', 'Equipo', 'team'), if (s.gestiona) ('gestion', 'Gestión', 'board'), ('perfil', 'Perfil', 'user')];
    if (!l.any((x) => x.$1 == en)) en = 'inicio';
    return Scaffold(
      backgroundColor: t.fondo, extendBody: true,
      body: PopScope(canPop: en == 'inicio', onPopInvokedWithResult: (ya, _) { if (!ya) setState(() => en = 'inicio'); }, child: AnimatedSwitcher(
        duration: Duration(milliseconds: quieto(c) ? 0 : 220), switchInCurve: salida,
        child: KeyedSubtree(key: ValueKey(en), child: switch (en) { 'equipo' => const Plantel(), 'gestion' => const Gestion(), 'perfil' => const PerfilPantalla(raiz: true), _ => Inicio(irA: (x) => setState(() => en = x)) }),
      )),
      bottomNavigationBar: SafeArea(minimum: const EdgeInsets.only(bottom: 10), child: Center(heightFactor: 1, child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14), padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: t.tarjeta, borderRadius: BorderRadius.circular(34), boxShadow: [BoxShadow(color: Color(t.noche ? 0x80000000 : 0x24141828), blurRadius: 24, offset: const Offset(0, 8))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [for (final (k, n, ic) in l) Flexible(child: Toque(
          al: () { HapticFeedback.selectionClick(); setState(() => en = k); }, nombre: k == 'gestion' && ns > 0 ? '$n, $ns por revisar' : n, elegido: en == k,
          child: AnimatedContainer(duration: const Duration(milliseconds: 240), curve: salida, constraints: const BoxConstraints(minHeight: 52, minWidth: 74), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), decoration: BoxDecoration(color: en == k ? t.boton : t.boton.withValues(alpha: 0), borderRadius: BorderRadius.circular(28)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [Icono(ic, tam: 20, color: en == k ? t.enBoton : t.tinta), if (k == 'gestion' && ns > 0) Positioned(right: -11, top: -5, child: Container(constraints: const BoxConstraints(minWidth: 17), height: 17, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(color: t.acento, borderRadius: BorderRadius.circular(9)), child: Text('$ns', style: texto(11, blanco, fuerte: true, alto: 1))))]),
              const SizedBox(height: 2), FittedBox(child: Text(n, style: texto(12, en == k ? t.enBoton : t.tinta, fuerte: true, alto: 1.15))),
            ]))))]),
      ))),
    );
  }
}

class Sello extends StatelessWidget {
  const Sello(this.k, {super.key});
  final Club k;
  @override
  Widget build(BuildContext c) => Container(width: 44, height: 44, padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Tema.of(c).tarjeta, shape: BoxShape.circle),
      child: k.logo != null ? Image.memory(k.logo!, fit: BoxFit.contain, gaplessPlayback: true) : Icono('escudo', color: Tema.of(c).enlace));
}

class Inicio extends StatelessWidget {
  const Inicio({super.key, required this.irA});
  final ValueChanged<String> irA;
  Future<void> _responde(BuildContext c, Practica p, bool v) async {
    HapticFeedback.mediumImpact();
    try { await Ses.lee(c).responde(p, v); if (c.mounted) avisa(c, v ? 'Listo, vas' : 'Gracias por avisar'); } catch (e) { if (c.mounted) avisa(c, explica(e)); }
  }

  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), t = Tema.of(c), k = s.club, yo = s.perfil;
    if (k == null || yo == null) return const SizedBox();
    final ag = s.agenda, p = ag.firstOrNull, ns = s.solicitudes.length, juega = s.yoM?.r == 'jug';
    final a = p == null ? null : s.asis[p.id], sus = a?.sus ?? false, mi = a?.r[s.cuenta?.uid];
    final eqJ = p == null ? <Miembro>[] : s.miembros.where((m) => m.r == 'jug' && m.eq.contains(p.eq)).toList(), van = eqJ.where((m) => a?.r[m.id] == 'si').length;
    final invito = s.miembros.length > 1 || ns > 0, listo = invito && s.horarios.isNotEmpty;
    return Pantalla(raiz: true, titulo_: 'Hola, ${yo.n}', bajada: k.n, accion: Sello(k), hijos: [
      const AvisoVersion(),
      if (ns > 0) Aviso(ns == 1 ? 'Una persona quiere entrar' : '$ns personas quieren entrar', accion: 'Revisar', al: () => abre(c, const AccesoClub())),
      if (p != null) Cancha(key: ValueKey(p.id), n: eqJ.isEmpty ? 1 : eqJ.length, on: van, l1: '$van', l2: van == 1 ? 'va' : 'van', r1: cortoDia(p.ini, s.ahora()), r2: '${dosC(p.ini.hour)}:${dosC(p.ini.minute)}')
      else Anillo(n: 3, on: 1 + (invito ? 1 : 0) + (s.horarios.isNotEmpty ? 1 : 0), logo: k.logo, l1: s.esCreador && !listo ? '${1 + (invito ? 1 : 0) + (s.horarios.isNotEmpty ? 1 : 0)}/3' : '${s.miembros.length}', l2: s.esCreador && !listo ? 'para partir' : 'en el club'),
      if (p != null && sus) const Aviso('Esta práctica está suspendida.'),
      if (p != null && juega && !sus) ...[
        Row(children: [
          Expanded(child: _Respuesta('No puedo', mi == 'no', false, () => _responde(c, p, false))), const SizedBox(width: 8),
          Expanded(flex: 2, child: _Respuesta(mi == 'si' ? 'Vas' : 'Voy', mi == 'si', true, () => _responde(c, p, true))),
        ]),
      ],
      if (p != null) Filas([
        Fila('${k.eq.length > 1 ? '${p.eq}, ' : 'Práctica, '}${diaT(p.ini)}', s: '${p.horas}${p.lug.isEmpty ? '' : ', ${p.lug}'}', icono: 'cal', fuerte: true, al: () => abre(c, DetallePractica(p))),
        for (final x in ag.skip(1).take(3)) Fila('${k.eq.length > 1 ? '${x.eq}, ' : ''}${k.eq.length > 1 ? diaT(x.ini) : mayus(diaT(x.ini))}', s: (s.asis[x.id]?.sus ?? false) ? 'Suspendida' : x.horas, icono: 'cal', al: () => abre(c, DetallePractica(x))),
      ]),
      if (p == null && !s.puede('agenda')) const Aviso('Todavía no hay prácticas. Cuando el club las arme, aparecen aquí y confirmas con un toque.'),
      if ((s.esCreador && !listo) || (p == null && s.puede('agenda'))) Filas([
        if (s.esCreador) Fila('Club creado', s: 'Cambiar logo y colores', icono: 'check', al: () => abre(c, const LogoYColores())),
        if (s.puede('miem')) Fila('Invita a tu equipo', s: invito ? '${s.miembros.length} en el club' : 'Con código QR o escrito', icono: invito ? 'check' : 'llave', fuerte: !invito, al: () => abre(c, const AccesoClub())),
        if (s.puede('agenda')) Fila(s.horarios.isEmpty ? 'Arma tus prácticas' : 'Prácticas', s: s.horarios.isEmpty ? 'Días, horas y duración' : s.horarios.values.first.resumen, icono: s.horarios.isEmpty ? 'cal' : 'check', fuerte: invito && s.horarios.isEmpty, al: () => abre(c, const EditaHorario())),
      ]),
      if (s.esCreador && !invito) const Parrafo('Nadie entra a tu club sin que tú lo aceptes.'),
      if (p != null && !juega && !sus) Text('Confirman los jugadores.', textAlign: TextAlign.center, style: texto(13, t.medio)),
    ]);
  }
}

class _Respuesta extends StatelessWidget {
  const _Respuesta(this.s, this.si, this.voy, this.al);
  final String s;
  final bool si, voy;
  final VoidCallback al;
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), f = voy ? t.acento : si ? t.boton : t.tarjeta, e = voy ? blanco : si ? t.enBoton : t.tinta;
    return Toque(al: al, nombre: s, elegido: si, child: AnimatedContainer(duration: const Duration(milliseconds: 240), curve: salida, constraints: const BoxConstraints(minHeight: 58), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 10), decoration: BoxDecoration(color: f, borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        AnimatedSwitcher(duration: const Duration(milliseconds: 260), transitionBuilder: (h, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: rebote), child: h), child: si ? Padding(key: const ValueKey(1), padding: const EdgeInsets.only(right: 7), child: Icono('check', color: e, grosor: 2.8)) : const SizedBox(key: ValueKey(0))),
        Flexible(child: Text(s, textAlign: TextAlign.center, style: texto(voy ? 18 : 15, e, fuerte: true))),
      ])));
  }
}

class DetallePractica extends StatefulWidget {
  const DetallePractica(this.p, {super.key});
  final Practica p;
  @override
  State<DetallePractica> createState() => _DetallePracticaE();
}

class _DetallePracticaE extends State<DetallePractica> with Espera {
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), p = widget.p, a = s.asis[p.id] ?? const Asistencia(), l = s.miembros.where((m) => m.r == 'jug' && m.eq.contains(p.eq)).toList();
    final gr = [('Van', l.where((m) => a.r[m.id] == 'si').toList()), ('No van', l.where((m) => a.r[m.id] == 'no').toList()), ('Sin responder', l.where((m) => a.r[m.id] == null).toList())];
    return Pantalla(titulo_: mayus(diaT(p.ini)), bajada: '${p.eq}, ${p.horas}', hijos: [
      if (a.sus) const Aviso('Esta práctica está suspendida.'),
      if (p.lug.isNotEmpty) Filas([Fila(p.lug, s: 'Abrir en el mapa', icono: 'pin', al: () => launchUrl(Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': p.lug}), mode: LaunchMode.externalApplication))]),
      if (!a.sus && s.yoM?.r == 'jug') Segmento<String?>(const [('no', 'No puedo'), ('si', 'Voy')], v: a.r[s.cuenta?.uid], al: (v) => intenta(() => s.responde(p, v == 'si'))),
      aviso,
      for (final (n, m) in gr) if (m.isNotEmpty) ...[Encabezado('$n, ${m.length}'), Filas([for (final x in m) Fila(x.n, numero: x.sigla, s: x.detalle, fuerte: n == 'Van')])],
      if (l.isEmpty) const Parrafo('Todavía no hay jugadores en este equipo.'),
      if (s.puede('agenda')) Pildora(a.sus ? 'Volver a activarla' : 'Suspender esta práctica', fondo: Tema.of(c).tarjeta, al: () async {
        if (!a.sus && !await confirma(c, '¿Suspender la práctica?', 'El equipo la ve como suspendida al abrir la app. Todavía no enviamos notificaciones.', 'Suspender')) return;
        await intenta(() => s.suspende(p, !a.sus));
      }),
      const Parrafo('Confirmar no es lo mismo que haber asistido.'),
    ]);
  }
}

class Plantel extends StatelessWidget {
  const Plantel({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), k = s.club, yo = s.cuenta?.uid;
    if (k == null) return const SizedBox();
    Fila f(Miembro m) => Fila(m.id == yo ? '${m.n} (tú)' : m.n, numero: m.sigla, s: '${m.detalle}${m.id == k.creador ? ', creador' : ''}', fuerte: m.id == yo, al: s.esCreador && m.id != yo ? () => abre(c, PermisosDe(m)) : null);
    return Pantalla(raiz: true, titulo_: 'Equipo', bajada: '${s.miembros.length} en ${k.n}', accion: Sello(k), hijos: [
      for (final e in k.eq) ...[
        if (k.eq.length > 1 && s.miembros.any((m) => m.eq.contains(e))) Encabezado(e),
        if (s.miembros.any((m) => m.eq.contains(e))) Filas([for (final m in s.miembros.where((m) => m.eq.contains(e))) f(m)]),
      ],
      if (s.puede('miem')) Boton('Invitar gente', segundo: true, icono: 'mas', al: () => abre(c, const AccesoClub())),
    ]);
  }
}

class Gestion extends StatelessWidget {
  const Gestion({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), k = s.club, ns = s.solicitudes.length;
    if (k == null) return const SizedBox();
    return Pantalla(raiz: true, titulo_: 'Gestión', bajada: s.esCreador ? 'Eres el creador' : 'Lo que te abrió el creador', accion: Sello(k), hijos: [
      if (ns > 0) Aviso(ns == 1 ? 'Una persona quiere entrar' : '$ns personas quieren entrar', accion: 'Revisar', al: () => abre(c, const AccesoClub())),
      Mosaicos([
        if (s.puede('miem')) Mosaico('Entrar al club', 'Código QR y solicitudes', 'llave', () => abre(c, const AccesoClub()), fuerte: true),
        if (s.puede('agenda')) Mosaico('Prácticas', s.horarios.isEmpty ? 'Sin horario todavía' : '${s.horarios.length} con horario', 'cal', () => abre(c, const EditaHorario())),
        if (s.esCreador) Mosaico('Permisos', 'Qué se le abre a cada uno', 'lock', () => abre(c, const Permisos())),
        if (s.puede('ajus')) Mosaico(s.esCreador ? 'Logo y colores' : 'Colores', 'Cómo se ve el club', 'ajuste', () => abre(c, const LogoYColores())),
      ]),
      const Parrafo('Tácticas, partidos, cuotas y fotos llegan en las próximas versiones.'),
    ]);
  }
}

class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({super.key, this.raiz = false});
  final bool raiz;
  @override
  State<PerfilPantalla> createState() => _PerfilPantallaE();
}

class _PerfilPantallaE extends State<PerfilPantalla> with Espera {
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), p = s.perfil, k = s.club, t = Tema.of(c);
    if (p == null) return const SizedBox();
    return Pantalla(raiz: widget.raiz, titulo_: p.n, bajada: papeles[p.r], hijos: [
      camisa(1, 1, p, l1: p.juega ? 'Nº ${p.d}' : '', r1: p.ps.isEmpty ? '' : p.ps.first, r2: p.ps.length > 1 ? 'y ${p.ps.length - 1} más' : ''),
      Filas([Fila(p.juega ? 'Nombre, número y posiciones' : 'Cambiar mi nombre', icono: 'shirt', al: () => abre(c, const EditaFicha()))]),
      Segmento<ThemeMode>(const [(ThemeMode.light, 'Claro'), (ThemeMode.dark, 'Oscuro'), (ThemeMode.system, 'Automático')], v: s.modo, al: s.cambiaModo),
      if (p.clubes.isNotEmpty || p.adulto) const Encabezado('Tus clubes'),
      if (p.clubes.isNotEmpty || p.adulto) Filas([
        for (final e in p.clubes.entries) Fila(e.value, icono: 'escudo', fuerte: e.key == p.act, s: e.key == p.act ? 'Estás aquí' : 'Cambiar a este club', al: e.key == p.act ? null : () => intenta(() => s.eligeClub(e.key))),
        if (p.adulto && p.clubes.isNotEmpty) Fila('Entrar a otro club', s: 'Con un código', icono: 'llave', al: () => abre(c, const Codigo())),
        if (p.adulto && p.clubes.isNotEmpty && p.r != 'apo') Fila('Crear otro club', icono: 'mas', al: () => abre(c, const CrearClub())),
      ]),
      aviso,
      const Encabezado('Cuenta'),
      Filas([
        Fila(s.cuenta?.email ?? 'Tu cuenta', s: 'Solo lo ves tú', icono: 'user'),
        if (k != null && !s.esCreador) Fila('Salir de ${k.n}', icono: 'undo', al: () async { if (await confirma(c, '¿Salir de ${k.n}?', 'Dejas de ver el club. Para volver tienes que pedir entrar de nuevo.', 'Salir')) await intenta(s.dejaClub); }),
        if (k != null && s.esCreador) Fila('Borrar ${k.n}', s: 'Se borra para todos', icono: 'x', al: () async { if (await confirma(c, '¿Borrar ${k.n}?', 'Se borran el club, sus prácticas y sus miembros para todos. No se puede deshacer.', 'Borrar el club')) await intenta(s.borraMiClub); }),
        Fila('Cerrar sesión', icono: 'back', al: () async { if (await confirma(c, '¿Cerrar sesión?', 'Tu perfil queda guardado.', 'Cerrar sesión')) await intenta(s.sale); }),
        Fila('Borrar mi cuenta', s: 'Y todos mis datos', icono: 'x', al: () => abre(c, const BorrarCuenta())),
      ]),
      Padding(padding: const EdgeInsets.all(4), child: Text('CourtIQ $versionApp, versión de prueba', textAlign: TextAlign.center, style: texto(13, t.medio))),
    ]);
  }
}

class EditaFicha extends StatefulWidget {
  const EditaFicha({super.key});
  @override
  State<EditaFicha> createState() => _EditaFichaE();
}

class _EditaFichaE extends State<EditaFicha> with Espera {
  late Perfil p = Ses.lee(context).perfil!;
  late final n = TextEditingController(text: p.n), d = TextEditingController(text: p.d);
  @override
  void dispose() { n.dispose(); d.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => Pantalla(titulo_: 'Tu ficha', bajada: 'Así te ve tu equipo', hijos: [
    camisa(1, 1, p),
    Campo('Nombre deportivo', ctl: n, ej: 'Nombre o apodo', max: 12, mayus: TextCapitalization.words, al: (v) => setState(() { p = p.con(n: v); mal = null; })),
    if (p.juega) EditaCamiseta(p: p, ctl: d, al: (x) => setState(() { p = x; mal = null; })),
    aviso,
    Boton('Guardar', icono: 'check', carga: carga, al: () async {
      if (n.text.trim().isEmpty) return falla('Escribe tu nombre o apodo.');
      if (p.juega && p.d.isEmpty) return falla('Elige un número del 0 al 99.');
      if (await intenta(() => Ses.lee(c).cambiaFicha(p.con(n: n.text.trim()))) && c.mounted) { avisa(c, 'Guardado'); Navigator.pop(c); }
    }),
  ]);
}

class BorrarCuenta extends StatefulWidget {
  const BorrarCuenta({super.key});
  @override
  State<BorrarCuenta> createState() => _BorrarCuentaE();
}

class _BorrarCuentaE extends State<BorrarCuenta> with Espera {
  final cl = TextEditingController();
  @override
  void dispose() { cl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c);
    return Pantalla(titulo_: 'Borrar mi cuenta', bajada: 'No se puede deshacer', hijos: [
      const Filas([Fila('Tu perfil y tu correo', icono: 'user'), Fila('Tu lugar en los clubes y tus respuestas', icono: 'team'), Fila('Los clubes que creaste, para todos', icono: 'escudo')]),
      if (s.conClave) Campo('Tu clave, para confirmar', ctl: cl, clave: true, sigue: TextInputAction.done) else const Parrafo('Para confirmar, te pedimos entrar con Google una vez más.'),
      aviso,
      Boton('Borrar mi cuenta', icono: 'x', carga: carga, al: () async {
        if (s.conClave && cl.text.isEmpty) return falla('Escribe tu clave.');
        if (!await confirma(c, '¿Borrar tu cuenta?', 'Se borra todo lo de la lista, ahora.', 'Borrar')) return;
        await intenta(() async { if (await s.confirmaQuien(cl.text)) await s.borraCuenta(); });
      }),
    ]);
  }
}
