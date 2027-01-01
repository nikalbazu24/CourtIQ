import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'club.dart';
import 'datos.dart';
import 'figuras.dart';
import 'piezas.dart';
import 'tema.dart';

/// Marca de Google para el botón de acceso, con sus cuatro colores.
class MarcaG extends StatelessWidget {
  const MarcaG({super.key});
  @override
  Widget build(BuildContext c) => CustomPaint(size: const Size.square(22), painter: _G());
}

class _G extends CustomPainter {
  @override
  void paint(Canvas k, Size s) {
    k.scale(s.width / 24);
    for (final (d, c) in const [
      ('M23.52 12.27C23.52 11.48 23.45 10.73 23.32 10H12V14.51H18.47C18.18 15.99 17.34 17.25 16.07 18.1V21.09H19.93C22.19 19 23.52 15.92 23.52 12.27Z', Color(0xFF4285F4)),
      ('M12 24C15.24 24 17.95 22.92 19.93 21.09L16.07 18.1C14.99 18.82 13.62 19.25 12 19.25C8.87 19.25 6.22 17.14 5.28 14.29H1.28V17.38C3.25 21.3 7.31 24 12 24Z', Color(0xFF34A853)),
      ('M5.28 14.29C5.03 13.57 4.9 12.8 4.9 12C4.9 11.2 5.04 10.43 5.28 9.71V6.62H1.28C0.46 8.24 0 10.06 0 12C0 13.94 0.46 15.76 1.28 17.38L5.28 14.29Z', Color(0xFFFBBC05)),
      ('M12 4.75C13.77 4.75 15.35 5.36 16.6 6.55L20.02 3.13C17.95 1.19 15.24 0 12 0C7.31 0 3.25 2.7 1.28 6.62L5.28 9.71C6.22 6.86 8.87 4.75 12 4.75Z', Color(0xFFEA4335)),
    ]) { k.drawPath(trazo(d), Paint()..color = c); }
  }
  @override
  bool shouldRepaint(_G v) => false;
}

/// Ayuda a las pantallas que esperan una respuesta: muestra carga, avisa si falla.
mixin Espera<T extends StatefulWidget> on State<T> {
  bool carga = false;
  String? mal;
  void falla(String s) => setState(() => mal = s);
  Future<bool> intenta(Future<void> Function() f) async {
    if (carga) return false;
    FocusScope.of(context).unfocus();
    setState(() { carga = true; mal = null; });
    try {
      await f();
      if (mounted) setState(() => carga = false);
      return true;
    } catch (e, s) {
      if (!mounted) return false;
      final x = explica(e);
      if (x.startsWith('Algo falló')) Ses.lee(context).avisaError?.call(e, s);
      setState(() { carga = false; mal = x; });
      return false;
    }
  }

  Widget? get aviso => mal == null ? null : Aviso(mal!);
}

Widget camisa(int n, int on, Perfil p, {String l1 = '', String l2 = '', String r1 = '', String r2 = ''}) =>
    Anillo(n: n, on: on, fig: 'camiseta', nombre: p.n.trim().isEmpty ? 'TU NOMBRE' : p.n.trim().toUpperCase(), numero: p.juega ? (p.d.isEmpty ? '?' : p.d) : '', l1: l1, l2: l2, r1: r1, r2: r2);

class Soy extends StatefulWidget {
  const Soy({super.key});
  @override
  State<Soy> createState() => _SoyE();
}

class _SoyE extends State<Soy> {
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), q = s.borrador, tot = q.juega ? 5 : 3, raiz = s.fase == Fase.sinPerfil;
    return Pantalla(titulo_: 'Te damos la bienvenida', bajada: 'Cuéntanos cómo vives el básquetbol', accion: raiz ? Pildora('Salir', al: s.sale, fondo: Tema.of(c).tarjeta) : null, hijos: [
      camisa(tot, 1, q, l1: '1 de $tot', l2: 'tu lugar', r1: '2 min', r2: 'y listo'),
      Opciones<String>('Yo', const [('jug', 'Juego'), ('pro', 'Entreno a un equipo'), ('apo', 'Acompaño a un menor')], si: (v) => v == q.r, al: (v) => setState(() => s.borrador = q.con(r: v))),
      Parrafo(q.juega ? 'Vas a ver tus prácticas y confirmar si vas.' : q.r == 'pro' ? 'Vas a armar las prácticas y ver quién va.' : 'Vas a ver las prácticas de su equipo.'),
      Boton('Continuar', al: () => abre(c, const Nombre())),
    ]);
  }
}

class Nombre extends StatefulWidget {
  const Nombre({super.key});
  @override
  State<Nombre> createState() => _NombreE();
}

class _NombreE extends State<Nombre> with Espera {
  late final ctl = TextEditingController(text: Ses.lee(context).borrador.n);
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), q = s.borrador, tot = q.juega ? 5 : 3;
    return Pantalla(titulo_: '¿Cómo te dicen?', bajada: q.juega ? 'Así te va a ver tu equipo en la cancha' : 'Así te va a ver el club', hijos: [
      camisa(tot, 2, q, l1: '2 de $tot', l2: 'tu nombre'),
      Campo('Nombre deportivo', ctl: ctl, ej: 'Nombre o apodo', max: 12, mayus: TextCapitalization.words, al: (v) => setState(() { s.borrador = q.con(n: v); mal = null; })),
      aviso,
      Boton('Continuar', al: () {
        if (ctl.text.trim().isEmpty) return falla('Escribe tu nombre o apodo para seguir.');
        s.borrador = q.con(n: ctl.text.trim());
        abre(c, q.juega ? const Numero() : const Cuenta());
      }),
    ]);
  }
}

/// Hasta 3 posiciones a la vez.
List<String>? eligePos(List<String> l, String v) => l.contains(v) ? (List.of(l)..remove(v)) : l.length >= 3 ? null : [...l, v];

class EditaCamiseta extends StatelessWidget {
  const EditaCamiseta({super.key, required this.p, required this.ctl, required this.al});
  final Perfil p;
  final TextEditingController ctl;
  final ValueChanged<Perfil> al;
  @override
  Widget build(BuildContext c) => Column(children: [
    Campo('Número de camiseta', ctl: ctl, ej: 'Del 0 al 99', max: 2, tipo: TextInputType.number, filtro: [FilteringTextInputFormatter.digitsOnly], al: (v) => al(p.con(d: v))),
    const SizedBox(height: 12),
    Opciones<String>('Juegas de, hasta 3', [for (final x in posiciones) (x, x), const ('', 'Aún no sé')], si: (v) => v.isEmpty ? p.ps.isEmpty : p.ps.contains(v), al: (v) {
      if (v.isEmpty) return al(p.con(ps: []));
      final l = eligePos(p.ps, v);
      l == null ? avisa(c, 'Máximo 3 posiciones. Quita una para cambiarla.') : al(p.con(ps: l));
    }),
  ]);
}

class Numero extends StatefulWidget {
  const Numero({super.key});
  @override
  State<Numero> createState() => _NumeroE();
}

class _NumeroE extends State<Numero> with Espera {
  late final ctl = TextEditingController(text: Ses.lee(context).borrador.d);
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), q = s.borrador;
    return Pantalla(titulo_: 'Tu número y posición', bajada: 'Los puedes cambiar cuando quieras', hijos: [
      camisa(5, 3, q, l1: '3 de 5', l2: 'tu número', r1: q.ps.isEmpty ? '' : '${q.ps.length} de 3', r2: q.ps.isEmpty ? '' : 'posiciones'),
      EditaCamiseta(p: q, ctl: ctl, al: (p) => setState(() { s.borrador = p; mal = null; })),
      aviso,
      Boton('Continuar', al: () => q.d.isEmpty ? falla('Elige un número del 0 al 99.') : abre(c, const Edad())),
    ]);
  }
}

const avisoMenor = 'Puedes crear tu perfil. Para entrar a un equipo te tiene que autorizar tu apoderado, y esa parte todavía no está lista en esta versión.';

class Edad extends StatefulWidget {
  const Edad({super.key});
  @override
  State<Edad> createState() => _EdadE();
}

class _EdadE extends State<Edad> with Espera {
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), q = s.borrador;
    return Pantalla(titulo_: '¿Qué edad tienes?', bajada: 'No pedimos tu fecha de nacimiento', hijos: [
      camisa(5, 4, q, l1: '4 de 5', l2: 'tu edad'),
      Opciones<String>('Tu edad', const [('adulto', '18 o más'), ('menor', 'Menor de 18')], si: (v) => v == q.edad, al: (v) => setState(() { s.borrador = q.con(edad: v); mal = null; })),
      if (q.edad == 'menor') const Aviso(avisoMenor),
      aviso,
      Boton('Continuar', al: () => q.edad.isEmpty ? falla('Elige una opción para seguir.') : abre(c, const Cuenta())),
    ]);
  }
}

final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
bool correoOk(String s) => _correo.hasMatch(s.trim());
const _malCorreo = 'Revisa el correo. Tiene que ser como nombre@correo.cl.';

class Cuenta extends StatefulWidget {
  const Cuenta({super.key});
  @override
  State<Cuenta> createState() => _CuentaE();
}

class _CuentaE extends State<Cuenta> with Espera {
  final co = TextEditingController(), cl = TextEditingController();
  bool conCorreo = false;
  @override
  void dispose() { co.dispose(); cl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), q = s.borrador, tot = q.juega ? 5 : 3;
    if (s.cuenta != null) {
      return Pantalla(titulo_: 'Guarda tu perfil', bajada: s.cuenta!.email, hijos: [
        camisa(tot, tot, q, l1: 'Último', l2: 'paso'), aviso,
        Boton('Guardar mi perfil', icono: 'check', carga: carga, al: () => intenta(s.guardaPerfil)),
      ]);
    }
    return Pantalla(titulo_: 'Guarda tu perfil', bajada: 'Con esto entras desde cualquier teléfono', hijos: [
      camisa(tot, tot, q, l1: 'Último', l2: 'paso'),
      Boton('Seguir con Google', segundo: true, marca: const MarcaG(), carga: carga && !conCorreo, al: () { setState(() => conCorreo = false); intenta(() => s.conGoogle(nuevo: true)); }),
      if (!conCorreo) Pildora('Usar correo y clave', al: () => setState(() => conCorreo = true), fondo: Colors.transparent, color: Tema.of(c).enlace),
      if (conCorreo) AutofillGroup(child: Column(children: [
        Campo('Correo', ctl: co, ej: 'nombre@correo.cl', tipo: TextInputType.emailAddress, auto: const [AutofillHints.email]), const SizedBox(height: 12),
        Campo('Clave', ctl: cl, ej: '8 caracteres o más', clave: true, auto: const [AutofillHints.newPassword], sigue: TextInputAction.done),
      ])),
      aviso,
      if (conCorreo) Boton('Crear mi cuenta', icono: 'check', carga: carga, al: () {
        if (!correoOk(co.text)) return falla(_malCorreo);
        if (cl.text.length < 8) return falla('La clave necesita 8 caracteres o más.');
        intenta(() => s.creaCuenta(co.text, cl.text));
      }),
      const Parrafo('Tu correo no se lo mostramos a nadie del club.'),
    ]);
  }
}

class Entrar extends StatefulWidget {
  const Entrar({super.key});
  @override
  State<Entrar> createState() => _EntrarE();
}

class _EntrarE extends State<Entrar> with Espera {
  final co = TextEditingController(), cl = TextEditingController();
  bool google = false;
  @override
  void dispose() { co.dispose(); cl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c);
    return Pantalla(titulo_: 'Qué bueno verte', bajada: 'Entra con tu cuenta', hijos: [
      Boton('Entrar con Google', segundo: true, marca: const MarcaG(), carga: carga && google, al: () { setState(() => google = true); intenta(s.conGoogle); }),
      AutofillGroup(child: Column(children: [
        Campo('Correo', ctl: co, ej: 'nombre@correo.cl', tipo: TextInputType.emailAddress, auto: const [AutofillHints.email]), const SizedBox(height: 12),
        Campo('Clave', ctl: cl, clave: true, auto: const [AutofillHints.password], sigue: TextInputAction.done),
      ])),
      aviso,
      Boton('Entrar', carga: carga && !google, al: () {
        if (!correoOk(co.text)) return falla(_malCorreo);
        if (cl.text.isEmpty) return falla('Escribe tu clave.');
        setState(() => google = false);
        intenta(() => s.entra(co.text, cl.text));
      }),
      Pildora('Olvidé mi clave', al: () => abre(c, Recuperar(correo: co.text)), fondo: Colors.transparent, color: Tema.of(c).enlace),
    ]);
  }
}

class Recuperar extends StatefulWidget {
  const Recuperar({super.key, this.correo = ''});
  final String correo;
  @override
  State<Recuperar> createState() => _RecuperarE();
}

class _RecuperarE extends State<Recuperar> with Espera {
  late final co = TextEditingController(text: widget.correo);
  @override
  void dispose() { co.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => Pantalla(titulo_: 'Recupera tu clave', bajada: 'Te enviamos un enlace al correo', hijos: [
    Campo('Correo', ctl: co, ej: 'nombre@correo.cl', tipo: TextInputType.emailAddress, auto: const [AutofillHints.email], sigue: TextInputAction.done),
    aviso,
    Boton('Enviar enlace', icono: 'check', carga: carga, al: () async {
      if (!correoOk(co.text)) return falla(_malCorreo);
      if (await intenta(() => Ses.lee(c).recupera(co.text)) && c.mounted) { avisa(c, 'Si ese correo tiene cuenta, le llega un enlace'); Navigator.pop(c); }
    }),
    const Parrafo('Si no llega, revisa el correo no deseado. Si creaste tu cuenta con Google, entra con ese botón.'),
  ]);
}

/// Sin club todavía: entrar con un código o crear uno.
class SinClub extends StatelessWidget {
  const SinClub({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), p = s.perfil;
    if (p == null) return const SizedBox();
    final men = !p.adulto;
    return Pantalla(raiz: true, titulo_: 'Hola, ${p.n}', bajada: 'Tu perfil está guardado. ¿Dónde vas a ${p.juega ? 'jugar' : p.r == 'pro' ? 'entrenar' : 'participar'}?', accion: BotonRedondo('user', nombre: 'Mi perfil', al: () => abre(c, const PerfilPantalla())), hijos: [
      camisa(5, 5, p, l1: p.juega ? 'Nº ${p.d}' : papeles[p.r]!, l2: p.juega ? (p.ps.isEmpty ? 'tu número' : p.ps.first.toLowerCase()) : 'tu perfil', r1: 'Sin club', r2: 'por ahora'),
      if (men) const Aviso(avisoMenor),
      if (!men) Mosaicos([
        Mosaico('Tengo un código', 'QR o escrito', 'llave', () => abre(c, const Codigo()), fuerte: true),
        if (p.r != 'apo') Mosaico('Crear mi club', 'Y quedo a cargo', 'team', () => abre(c, const CrearClub())),
      ]),
      if (p.clubes.isNotEmpty) Filas([for (final e in p.clubes.entries) Fila(e.value, icono: 'escudo', s: e.key == p.act ? 'Ya no estás dentro' : 'Entrar', al: () async { try { await s.eligeClub(e.key == p.act ? null : e.key); } catch (x) { if (c.mounted) avisa(c, explica(x)); } })]),
    ]);
  }
}

class Codigo extends StatefulWidget {
  const Codigo({super.key, this.inicial = ''});
  final String inicial;
  @override
  State<Codigo> createState() => _CodigoE();
}

class _CodigoE extends State<Codigo> with Espera {
  late final ctl = TextEditingController(text: Sesion.conGuion(Sesion.limpia(widget.inicial)));
  @override
  void initState() {
    super.initState();
    if (widget.inicial.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _busca());
  }
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  Future<void> _busca() async {
    Invitacion? i;
    if (await intenta(() async => i = await Ses.lee(context).buscaCodigo(ctl.text)) && mounted && i != null) await abre(context, Invitado(i!));
  }

  @override
  Widget build(BuildContext c) => Pantalla(titulo_: 'Tu invitación', bajada: 'La envía tu club', hijos: [
    Boton('Escanear código QR', segundo: true, icono: 'cam', al: () async {
      final x = await abre<String>(c, const Escanear());
      if (x == null || !mounted) return;
      ctl.text = Sesion.conGuion(Sesion.limpia(x));
      await _busca();
    }),
    Campo('O escribe el código', ctl: ctl, ej: 'ABC-234', max: 60, mayus: TextCapitalization.characters, sigue: TextInputAction.done, al: (_) { if (mal != null) setState(() => mal = null); }),
    aviso,
    Boton('Buscar mi club', carga: carga, al: _busca),
    const Parrafo('El código solo sirve para pedir entrar. El creador del club acepta a cada persona.'),
  ]);
}

class Escanear extends StatefulWidget {
  const Escanear({super.key});
  @override
  State<Escanear> createState() => _EscanearE();
}

class _EscanearE extends State<Escanear> {
  final cam = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool ya = false;
  @override
  void dispose() { cam.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c);
    return Pantalla(titulo_: 'Escanea el código', bajada: 'Apunta al QR de tu club', hijos: [
      ClipRRect(borderRadius: BorderRadius.circular(30), child: AspectRatio(aspectRatio: 1, child: Stack(fit: StackFit.expand, children: [
        MobileScanner(
          controller: cam,
          onDetect: (x) {
            final v = x.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
            if (v == null || ya) return;
            if (!v.contains('unirse/') && Sesion.limpia(v).length != 6) return;
            ya = true;
            HapticFeedback.mediumImpact();
            Navigator.pop(c, v);
          },
          errorBuilder: (c, e) => ColoredBox(color: t.tarjeta, child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(
            e.errorCode == MobileScannerErrorCode.permissionDenied ? 'La app no tiene permiso para usar la cámara. Actívalo en los ajustes del teléfono, o escribe el código.' : 'No pudimos abrir la cámara. Escribe el código.', textAlign: TextAlign.center, style: texto(15, t.tinta))))),
        ),
        IgnorePointer(child: Padding(padding: const EdgeInsets.all(44), child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: blanco, width: 4), borderRadius: BorderRadius.circular(28))))),
      ]))),
      Boton('Escribir el código', segundo: true, icono: 'chat', al: () => Navigator.pop(c)),
      const Parrafo('La cámara se abre solo aquí y no guarda fotos.'),
    ]);
  }
}

class Invitado extends StatefulWidget {
  const Invitado(this.i, {super.key});
  final Invitacion i;
  @override
  State<Invitado> createState() => _InvitadoE();
}

class _InvitadoE extends State<Invitado> with Espera {
  late String? eq = widget.i.eq.length == 1 ? widget.i.eq.first : null;
  @override
  Widget build(BuildContext c) {
    final i = widget.i, p = Ses.of(c).perfil!;
    return Pantalla(titulo_: i.n, bajada: 'Te invitó a entrar', hijos: [
      camisa(2, 1, p, l1: '1 de 2', l2: 'tú pides', r1: 'Después', r2: 'te aceptan'),
      if (i.eq.length > 1) Opciones<String>('¿A qué equipo vas?', [for (final e in i.eq) (e, e)], si: (v) => v == eq, al: (v) => setState(() { eq = v; mal = null; })),
      const Encabezado('Lo que va a ver el club'),
      Filas([Fila(p.n, numero: p.juega && p.d.isNotEmpty ? p.d : p.n.characters.first.toUpperCase(), s: p.juega ? (p.ps.isEmpty ? 'Jugador' : p.ps.join(', ')) : papeles[p.r])]),
      aviso,
      Boton('Pedir entrar', icono: 'check', carga: carga, al: () => eq == null ? falla('Elige tu equipo.') : intenta(() => Ses.lee(c).pide(i, eq!))),
    ]);
  }
}

class EnEspera extends StatefulWidget {
  const EnEspera({super.key});
  @override
  State<EnEspera> createState() => _EnEsperaE();
}

class _EnEsperaE extends State<EnEspera> with Espera {
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c), x = s.pedida, no = x?.est == 'no', n = s.perfil?.clubes[s.perfil?.act] ?? 'Tu club';
    return Pantalla(raiz: true, titulo_: no ? 'No te aceptaron' : 'Solicitud enviada', bajada: '$n${x == null ? '' : ', ${x.equipo}'}', accion: BotonRedondo('user', nombre: 'Mi perfil', al: () => abre(c, const PerfilPantalla())), hijos: [
      Anillo(n: 2, on: 1, fig: 'llave', l1: '1/2', l2: 'listo', r1: no ? '' : 'Pronto', r2: no ? '' : 'te aceptan'),
      Filas([const Fila('Pediste entrar', s: 'El club ya lo tiene', icono: 'check', fuerte: true), Fila('El creador te acepta', s: no ? 'No aceptó esta solicitud' : 'Esta pantalla cambia sola cuando lo haga', icono: 'llave')]),
      const Parrafo('Mientras esperas no ves nada del club, y el club solo ve tu nombre, número y posición.'),
      aviso,
      Boton(no ? 'Usar otro código' : 'Cancelar y usar otro código', segundo: true, icono: 'undo', carga: carga, al: () => intenta(s.dejaClub)),
    ]);
  }
}
