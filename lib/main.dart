import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'acceso.dart';
import 'datos.dart';
import 'inicio.dart';
import 'intro.dart';
import 'piezas.dart';
import 'tema.dart';

/// Recibe los enlaces courtiq://unirse/CODIGO que abre la cámara del teléfono.
class Enlaces with WidgetsBindingObserver {
  final codigo = ValueNotifier<String?>(null);
  static String? saca(String s) => RegExp(r'^courtiq:/+unirse/([A-Za-z0-9-]{6,7})').firstMatch(s)?.group(1);
  bool toma(String s) { final c = saca(s); if (c == null) return false; codigo.value = c; return true; }
  @override
  Future<bool> didPushRouteInformation(RouteInformation r) async => toma(r.uri.toString());
}

Future<void> main() async {
  final b = WidgetsFlutterBinding.ensureInitialized(), en = Enlaces();
  b.addObserver(en);
  en.toma(b.platformDispatcher.defaultRouteName);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await Firebase.initializeApp();
  final cr = FirebaseCrashlytics.instance;
  FlutterError.onError = (e) { FlutterError.presentError(e); cr.recordFlutterFatalError(e); };
  PlatformDispatcher.instance.onError = (e, s) { cr.recordError(e, s, fatal: true); return true; };
  await cr.setCrashlyticsCollectionEnabled(!kDebugMode);
  final s = Sesion(FirebaseAuth.instance, FirebaseFirestore.instance, prefs: await SharedPreferences.getInstance(), avisaError: (e, t) => unawaited(cr.recordError(e, t)));
  runApp(CourtIQ(s, enlaces: en));
}

class CourtIQ extends StatefulWidget {
  const CourtIQ(this.s, {super.key, this.enlaces});
  final Sesion s;
  final Enlaces? enlaces;
  @override
  State<CourtIQ> createState() => _CourtIQE();
}

class _CourtIQE extends State<CourtIQ> {
  final nav = GlobalKey<NavigatorState>();
  late Fase antes;
  String? cidAntes;
  @override
  void initState() {
    super.initState();
    antes = widget.s.fase;
    cidAntes = widget.s.perfil?.act;
    widget.s.addListener(_cambio);
    widget.enlaces?.codigo.addListener(_enlace);
    WidgetsBinding.instance.addPostFrameCallback((_) => _enlace());
  }

  @override
  void dispose() { widget.s.removeListener(_cambio); widget.enlaces?.codigo.removeListener(_enlace); super.dispose(); }

  /// Al cambiar de lugar (entrar, salir, ser aceptado) se cierra lo que estaba abierto encima.
  void _cambio() {
    final f = widget.s.fase, cid = widget.s.perfil?.act;
    if (f == antes && cid == cidAntes) return;
    final v = antes;
    antes = f;
    cidAntes = cid;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (f != Fase.cargando) nav.currentState?.popUntil((r) => r.isFirst);
      _enlace();
      final c = nav.currentContext;
      if (c != null && c.mounted && f == Fase.dentro && v == Fase.espera) avisa(c, 'Te aceptaron. Ya eres del club', en: nav.currentState?.overlay);
    });
  }

  void _enlace() {
    final x = widget.enlaces?.codigo.value, s = widget.s, c = nav.currentContext;
    if (x == null || c == null || !(s.perfil?.adulto ?? false) || !const {Fase.sinClub, Fase.dentro, Fase.espera}.contains(s.fase)) return;
    widget.enlaces!.codigo.value = null;
    abre(c, Codigo(inicial: x));
  }

  @override
  Widget build(BuildContext c) => Ses(s: widget.s, child: ListenableBuilder(listenable: widget.s, builder: (c, _) => MaterialApp(
    title: 'CourtIQ', debugShowCheckedModeBanner: false, navigatorKey: nav,
    themeMode: widget.s.modo, theme: _tema(Brightness.light), darkTheme: _tema(Brightness.dark),
    onGenerateRoute: (r) => MaterialPageRoute<void>(settings: const RouteSettings(name: '/'), builder: (_) => const Puerta()),
    onGenerateInitialRoutes: (_) => [MaterialPageRoute<void>(settings: const RouteSettings(name: '/'), builder: (_) => const Puerta())],
    builder: (c, h) {
      final no = Theme.of(c).brightness == Brightness.dark, m = MediaQuery.of(c);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, statusBarIconBrightness: no || widget.s.fase == Fase.fuera ? Brightness.light : Brightness.dark, statusBarBrightness: no ? Brightness.dark : Brightness.light, systemNavigationBarIconBrightness: no ? Brightness.light : Brightness.dark),
        child: MediaQuery(data: m.copyWith(textScaler: m.textScaler.clamp(maxScaleFactor: 1.6)), child: Tema(tono: Tono.de(widget.s.club?.mez, no), child: h!)),
      );
    },
  )));

  ThemeData _tema(Brightness b) => ThemeData(brightness: b, fontFamily: 'Figtree', splashFactory: NoSplash.splashFactory, scaffoldBackgroundColor: Color(b == Brightness.dark ? 0xFF0E121B : 0xFFF0F1F4));
}

/// Decide qué se ve según quién eres y dónde estás.
class Puerta extends StatelessWidget {
  const Puerta({super.key});
  @override
  Widget build(BuildContext c) {
    final s = Ses.of(c);
    return AnimatedSwitcher(duration: Duration(milliseconds: quieto(c) ? 0 : 320), child: KeyedSubtree(key: ValueKey('${s.fase}${s.perfil?.act ?? ''}'), child: switch (s.fase) {
      Fase.cargando => const _Cargando(),
      Fase.fuera => Portada(nuevo: () => abre(c, const Soy()), tengo: () => abre(c, const Entrar())),
      Fase.sinPerfil => const Soy(),
      Fase.sinClub => const SinClub(),
      Fase.espera => const EnEspera(),
      Fase.dentro => const Casa(),
    }));
  }
}

class _Cargando extends StatefulWidget {
  const _Cargando();
  @override
  State<_Cargando> createState() => _CargandoE();
}

class _CargandoE extends State<_Cargando> {
  bool tarda = false;
  Timer? r;
  @override
  void initState() { super.initState(); r = Timer(const Duration(seconds: 10), () { if (mounted) setState(() => tarda = true); }); }
  @override
  void dispose() { r?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    final t = Tema.of(c), s = Ses.of(c);
    return Scaffold(backgroundColor: t.fondo, body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      ClipOval(child: Image.asset('assets/dibujos/logo.png', width: 84, height: 84)), const SizedBox(height: 20),
      if (!tarda && s.error == null) SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: t.anillo))
      else ...[Text('No pudimos conectar. Revisa tu internet: la app sigue intentando.', textAlign: TextAlign.center, style: texto(15, t.tinta)), const SizedBox(height: 14), Pildora('Cerrar sesión', fondo: t.tarjeta, al: s.sale)],
    ]))));
  }
}
