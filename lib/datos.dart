import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tema.dart';

typedef Mapa = Map<String, dynamic>;
const posiciones = ['Base', 'Escolta', 'Alero', 'Ala-pívot', 'Pívot'];
const equipos = ['Adulto', 'Femenino', 'U17', 'U15', 'U13'];
const papeles = {'jug': 'Jugador', 'pro': 'Entrenador', 'apo': 'Apoderado'};

/// Llaves que ya abren algo en esta versión. Las demás llegan con sus pantallas.
const llaves = [
  ('agenda', 'Prácticas', 'cal', 'Arma los horarios y suspende prácticas.'),
  ('miem', 'Invitar gente', 'team', 'Comparte el código del club. No acepta ni da permisos.'),
  ('ajus', 'Colores del club', 'ajuste', 'Cambia la mezcla de colores. El logo no.'),
];

List<String> _ls(Object? x) => x is List ? [for (final e in x) '$e'] : [];

class Perfil {
  const Perfil({this.n = '', this.d = '', this.ps = const [], this.r = 'jug', this.edad = '', this.clubes = const {}, this.act});
  final String n, d, r, edad;
  final List<String> ps;
  final Map<String, String> clubes;
  final String? act;
  factory Perfil.de(Mapa m) => Perfil(
      n: '${m['n'] ?? ''}', d: '${m['d'] ?? ''}', ps: _ls(m['ps']), r: '${m['r'] ?? 'jug'}', edad: '${m['edad'] ?? ''}',
      clubes: {for (final e in ((m['clubes'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'}, act: m['act'] as String?);
  Mapa get ficha => {'n': n, 'd': d, 'ps': ps};
  Perfil con({String? n, String? d, List<String>? ps, String? r, String? edad}) => Perfil(n: n ?? this.n, d: d ?? this.d, ps: ps ?? this.ps, r: r ?? this.r, edad: edad ?? this.edad, clubes: clubes, act: act);
  bool get juega => r == 'jug';
  bool get adulto => edad == 'adulto';
}

class Club {
  Club(this.id, Mapa m)
      : n = '${m['n'] ?? ''}', creador = '${m['creador'] ?? ''}', eq = _ls(m['eq']), cod = '${m['cod'] ?? ''}',
        mez = m['mez'] is Map ? Mezcla.de(Map<String, dynamic>.from(m['mez'] as Map)) : Mezcla.base, logo = _b(m['logo']);
  static Uint8List? _b(Object? x) { try { return x is String && x.isNotEmpty ? base64Decode(x) : null; } catch (_) { return null; } }
  final String id, n, creador, cod;
  final List<String> eq;
  final Mezcla mez;
  final Uint8List? logo;
}

class Miembro {
  Miembro(this.id, Mapa m) : n = '${m['n'] ?? ''}', d = '${m['d'] ?? ''}', ps = _ls(m['ps']), r = '${m['r'] ?? 'jug'}', eq = _ls(m['eq']), k = _ls(m['k']);
  final String id, n, d, r;
  final List<String> ps, eq, k;
  String get detalle => r == 'jug' ? (ps.isEmpty ? 'Jugador' : ps.join(', ')) : papeles[r] ?? '';
  String get sigla => d.isNotEmpty ? d : (n.isEmpty ? '?' : n.characters.first.toUpperCase());
}

class Solicitud extends Miembro {
  Solicitud(super.id, super.m) : est = '${m['est'] ?? 'pide'}', equipo = '${m['eqp'] ?? ''}';
  final String est, equipo;
}

class Invitacion {
  Invitacion(this.cod, Mapa m) : club = '${m['c'] ?? ''}', n = '${m['n'] ?? ''}', eq = _ls(m['eq']), vence = (m['vence'] as Timestamp?)?.toDate();
  final String cod, club, n;
  final List<String> eq;
  final DateTime? vence;
}

const _dl = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
String dosC(int n) => '$n'.padLeft(2, '0');
String horaT(int m) => '${dosC(m ~/ 60 % 24)}:${dosC(m % 60)}';
String diaN(int i) => _dl[i];
String diaT(DateTime d) => '${_dl[d.weekday - 1]} ${d.day} de ${meses[d.month - 1]}';
String mayus(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
String junta(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} y ${l.last}';
String cortoDia(DateTime d, DateTime hoy) {
  final n = DateTime(d.year, d.month, d.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inHours;
  return n < 12 ? 'Hoy' : n < 36 ? 'Mañana' : '${mayus(_dl[d.weekday - 1].substring(0, 3))} ${d.day}';
}

class Horario {
  const Horario({this.dias = const {0: (1230, 90)}, this.rep = 'semana', this.lug = '', required this.desde});
  final Map<int, (int, int)> dias;
  final String rep, lug;
  final DateTime desde;
  factory Horario.de(Mapa m) => Horario(
      dias: {for (final e in ((m['dias'] as Map?) ?? const {}).entries) int.parse('${e.key}'): ((e.value as Map)['h'] as int, (e.value as Map)['d'] as int)},
      rep: '${m['rep'] ?? 'semana'}', lug: '${m['lug'] ?? ''}', desde: DateTime.tryParse('${m['desde']}') ?? DateTime(2027));
  Mapa get mapa => {'dias': {for (final e in dias.entries) '${e.key}': {'h': e.value.$1, 'd': e.value.$2}}, 'rep': rep, 'lug': lug, 'desde': fecha(desde)};
  Horario con({Map<int, (int, int)>? dias, String? rep, String? lug}) => Horario(dias: dias ?? this.dias, rep: rep ?? this.rep, lug: lug ?? this.lug, desde: desde);

  /// "Lun y Mié 20:30"
  String get resumen {
    final g = <String, List<String>>{};
    for (final k in dias.keys.toList()..sort()) { g.putIfAbsent(horaT(dias[k]!.$1), () => []).add(mayus(_dl[k].substring(0, 3))); }
    return g.entries.map((e) => '${junta(e.value)} ${e.key}').join(', ');
  }
}

String fecha(DateTime d) => '${d.year}-${dosC(d.month)}-${dosC(d.day)}';

class Practica {
  const Practica(this.eq, this.ini, this.dur, this.lug);
  final String eq, lug;
  final DateTime ini;
  final int dur;
  String get id => '${eq}_${fecha(ini).replaceAll('-', '')}';
  String get horas => '${dosC(ini.hour)}:${dosC(ini.minute)} a ${horaT(ini.hour * 60 + ini.minute + dur)}';
}

/// Las prácticas que vienen según el horario, desde ahora.
List<Practica> proximas(Map<String, Horario> hs, Iterable<String> eqs, DateTime ahora, {int dias = 28}) {
  final r = <Practica>[];
  for (final e in eqs) {
    final h = hs[e];
    if (h == null) continue;
    final ini = DateTime(h.desde.year, h.desde.month, h.desde.day), lunes = DateTime(ini.year, ini.month, ini.day - ini.weekday + 1);
    for (var i = 0; i < dias; i++) {
      final d = DateTime(ahora.year, ahora.month, ahora.day + i), x = h.dias[d.weekday - 1];
      if (x == null || d.isBefore(ini)) continue;
      final pas = (d.difference(lunes).inHours / 24).round();
      if (h.rep == 'dos' && pas ~/ 7 % 2 == 1) continue;
      if (h.rep == 'una' && (d.difference(ini).inHours / 24).round() >= 7) continue;
      final p = Practica(e, DateTime(d.year, d.month, d.day, x.$1 ~/ 60, x.$1 % 60), x.$2, h.lug);
      if (p.ini.add(Duration(minutes: p.dur)).isAfter(ahora)) r.add(p);
    }
  }
  return r..sort((a, b) => a.ini.compareTo(b.ini));
}

class Asistencia {
  const Asistencia({this.sus = false, this.r = const {}});
  final bool sus;
  final Map<String, String> r;
}

/// Lo que salió mal, dicho para quien usa la app.
class Falla implements Exception {
  const Falla(this.s);
  final String s;
  @override
  String toString() => s;
}

String explica(Object e) {
  if (e is Falla) return e.s;
  if (e is TimeoutException) return 'No hay conexión con el club. Revisa tu internet y prueba de nuevo.';
  final c = e is FirebaseException ? e.code : '';
  return switch (c) {
    'email-already-in-use' => 'Ese correo ya tiene cuenta. Vuelve y toca "Ya tengo cuenta".',
    'invalid-email' => 'Revisa el correo. Tiene que ser como nombre@correo.cl.',
    'weak-password' || 'password-does-not-meet-requirements' => 'La clave necesita 8 caracteres o más.',
    'invalid-credential' || 'wrong-password' || 'user-not-found' => 'El correo o la clave no coinciden.',
    'too-many-requests' => 'Muchos intentos seguidos. Espera unos minutos.',
    'network-request-failed' || 'unavailable' => 'No hay conexión. Revisa tu internet y prueba de nuevo.',
    'permission-denied' => 'El club no te permite hacer eso.',
    'account-exists-with-different-credential' => 'Ese correo ya entra con clave. Usa correo y clave.',
    _ => 'Algo falló y ya quedó avisado. Prueba de nuevo.',
  };
}

enum Fase { cargando, fuera, sinPerfil, sinClub, espera, dentro }

class Sesion extends ChangeNotifier {
  Sesion(this.auth, this.db, {DateTime Function()? reloj, this.prefs, this.avisaError}) : ahora = reloj ?? DateTime.now {
    final v = prefs?.getString('modo');
    modo = v == 'claro' ? ThemeMode.light : v == 'oscuro' ? ThemeMode.dark : ThemeMode.system;
    _sa = auth.authStateChanges().listen(_entra);
  }
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final SharedPreferences? prefs;
  final DateTime Function() ahora;
  final void Function(Object, StackTrace?)? avisaError;

  late ThemeMode modo;
  Fase fase = Fase.cargando;
  Perfil? perfil;
  Perfil borrador = const Perfil();
  Club? club;
  Solicitud? pedida;
  Miembro? yoM;
  List<Miembro> miembros = [];
  List<Solicitud> solicitudes = [];
  Map<String, Horario> horarios = {};
  Map<String, Asistencia> asis = {};
  Object? error;
  String? codigoPendiente;

  StreamSubscription<User?>? _sa;
  StreamSubscription<Object?>? _su, _sm, _sp;
  final List<StreamSubscription<Object?>> _sc = [];
  final Map<String, List<StreamSubscription<Object?>>> _sq = {};
  String? _cid;
  bool _creando = false;

  String get uid => auth.currentUser!.uid;
  User? get cuenta => auth.currentUser;
  bool get esCreador => club != null && club!.creador == auth.currentUser?.uid;
  bool puede(String k) => esCreador || (yoM?.k.contains(k) ?? false);
  bool get gestiona => esCreador || (yoM?.k.isNotEmpty ?? false);
  Iterable<String> get misEquipos => esCreador ? club!.eq : (yoM?.eq ?? const []);

  DocumentReference<Mapa> get _u => db.collection('users').doc(uid);
  DocumentReference<Mapa> _c(String c) => db.collection('clubs').doc(c);
  CollectionReference<Mapa> get _codigos => db.collection('codigos');

  void _mal(Object e, [StackTrace? s]) { avisaError?.call(e, s); }
  Future<T> _red<T>(Future<T> f) => f.timeout(const Duration(seconds: 15));

  void cambiaModo(ThemeMode m) {
    modo = m;
    prefs?.setString('modo', m == ThemeMode.light ? 'claro' : m == ThemeMode.dark ? 'oscuro' : 'sistema');
    notifyListeners();
  }

  // ---- escuchar ----
  void _suelta({bool todo = false}) {
    for (final s in _sc) { s.cancel(); }
    _sc.clear();
    for (final l in _sq.values) { for (final s in l) { s.cancel(); } }
    _sq.clear();
    _sm?.cancel(); _sp?.cancel(); _sm = _sp = null;
    _cid = null; club = null; yoM = null; pedida = null; miembros = []; solicitudes = []; horarios = {}; asis = {};
    if (todo) { _su?.cancel(); _su = null; perfil = null; }
  }

  void _pon(Fase f) { fase = f; notifyListeners(); }

  void _entra(User? u) {
    _suelta(todo: true);
    if (u == null) return _pon(Fase.fuera);
    _pon(Fase.cargando);
    _su = _u.snapshots().listen((d) {
      error = null;
      if (!d.exists) {
        if (d.metadata.isFromCache && !_creando) return;
        if (!_creando) { perfil = null; _pon(Fase.sinPerfil); }
        return;
      }
      _creando = false;
      perfil = Perfil.de(d.data()!);
      _mira(perfil!.act);
    }, onError: (Object e, StackTrace s) { _mal(e, s); error = e; notifyListeners(); });
  }

  void _mira(String? cid) {
    if (cid == null) { _suelta(); return _pon(Fase.sinClub); }
    if (cid == _cid) return notifyListeners();
    _suelta();
    _cid = cid;
    _pon(Fase.cargando);
    _sm = _c(cid).collection('miembros').doc(uid).snapshots().listen((d) {
      if (_cid != cid) return;
      if (d.exists) { yoM = Miembro(d.id, d.data()!); _sp?.cancel(); _sp = null; pedida = null; _adentro(cid); return; }
      if (d.metadata.isFromCache) return;
      if (yoM != null) { _suelta(); return _mira(cid); }
      _sp ??= _c(cid).collection('solicitudes').doc(uid).snapshots().listen((s) {
        if (_cid != cid || yoM != null) return;
        if (!s.exists) {
          if (s.metadata.isFromCache) return;
          if (pedida == null) return _pon(Fase.sinClub);
          pedida = null; // puede ser que lo estén aceptando justo ahora
          Future<void>.delayed(const Duration(seconds: 2), () { if (_cid == cid && yoM == null && pedida == null) _pon(Fase.sinClub); });
          return;
        }
        pedida = Solicitud(s.id, s.data()!);
        _pon(Fase.espera);
      }, onError: (Object e, StackTrace s) { _mal(e, s); _pon(Fase.sinClub); });
    }, onError: (Object e, StackTrace s) { _mal(e, s); error = e; notifyListeners(); });
  }

  void _adentro(String cid) {
    if (_sc.isNotEmpty) return notifyListeners();
    void oye<T>(Stream<T> s, void Function(T) f) => _sc.add(s.listen((x) { if (_cid == cid) { f(x); } }, onError: (Object e, StackTrace t) {
      if (e is FirebaseException && e.code == 'permission-denied') return; // ya no es del club: lo resuelve la ficha
      _mal(e, t);
    }));
    oye(_c(cid).snapshots(), (d) {
      if (!d.exists) return;
      final antes = club;
      club = Club(d.id, d.data()!);
      if (antes == null && esCreador) {
        oye(_c(cid).collection('solicitudes').where('est', isEqualTo: 'pide').snapshots(), (q) { solicitudes = [for (final x in q.docs) Solicitud(x.id, x.data())]; notifyListeners(); });
      }
      _asisten();
      _pon(Fase.dentro);
    });
    oye(_c(cid).collection('miembros').snapshots(), (q) {
      miembros = [for (final x in q.docs) Miembro(x.id, x.data())]..sort((a, b) => (int.tryParse(a.d) ?? 999).compareTo(int.tryParse(b.d) ?? 999));
      notifyListeners();
    });
    oye(_c(cid).collection('horarios').snapshots(), (q) { horarios = {for (final x in q.docs) x.id: Horario.de(x.data())}; _asisten(); notifyListeners(); });
  }

  List<Practica> get agenda => club == null ? const [] : proximas(horarios, misEquipos.where(club!.eq.contains), ahora());

  /// Solo se escuchan las próximas prácticas, para no gastar lecturas.
  void _asisten() {
    final cid = _cid;
    if (cid == null) return;
    final ids = {for (final p in agenda.take(4)) p.id};
    for (final k in _sq.keys.where((k) => !ids.contains(k)).toList()) { for (final s in _sq.remove(k)!) { s.cancel(); } }
    for (final id in ids.where((k) => !_sq.containsKey(k))) {
      final d = _c(cid).collection('actividades').doc(id);
      void err(Object e, StackTrace t) { if (!(e is FirebaseException && e.code == 'permission-denied')) _mal(e, t); }
      _sq[id] = [
        d.snapshots().listen((x) { asis = {...asis, id: Asistencia(sus: x.data()?['sus'] == true, r: asis[id]?.r ?? const {})}; notifyListeners(); }, onError: err),
        d.collection('respuestas').snapshots().listen((q) { asis = {...asis, id: Asistencia(sus: asis[id]?.sus ?? false, r: {for (final x in q.docs) x.id: '${x.data()['v']}'})}; notifyListeners(); }, onError: err),
      ];
    }
  }

  void refresca() { _asisten(); notifyListeners(); }

  // ---- cuenta ----
  Future<void> creaCuenta(String correo, String clave) async {
    _creando = true;
    try {
      await _red(auth.createUserWithEmailAndPassword(email: correo.trim(), password: clave));
      await guardaPerfil();
    } catch (_) { _creando = false; rethrow; }
  }

  Future<void> guardaPerfil() => _red(_u.set({...borrador.ficha, 'r': borrador.r, 'edad': borrador.juega ? borrador.edad : 'adulto', 'clubes': <String, String>{}, 'act': null, 'f': FieldValue.serverTimestamp()}));
  Future<void> entra(String correo, String clave) => _red(auth.signInWithEmailAndPassword(email: correo.trim(), password: clave));
  Future<void> recupera(String correo) => _red(auth.sendPasswordResetEmail(email: correo.trim()));

  static bool _gListo = false;
  Future<AuthCredential?> _google() async {
    final g = GoogleSignIn.instance;
    if (!_gListo) { await g.initialize(); _gListo = true; }
    try {
      final c = await g.authenticate();
      return GoogleAuthProvider.credential(idToken: c.authentication.idToken);
    } on GoogleSignInException catch (e, s) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) return null;
      _mal(e, s);
      throw const Falla('No se pudo entrar con Google. Prueba de nuevo o usa correo y clave.');
    }
  }

  /// Devuelve false si la persona cerró la ventana de Google. [nuevo] guarda el perfil recién armado.
  Future<bool> conGoogle({bool nuevo = false}) async {
    final c = await _google();
    if (c == null) return false;
    _creando = nuevo;
    try {
      await _red(auth.signInWithCredential(c));
      if (nuevo) {
        final d = await _red(_u.get());
        if (!d.exists) await guardaPerfil();
      }
    } catch (_) { _creando = false; rethrow; }
    return true;
  }

  Future<void> sale() async {
    if (_gListo) { try { await GoogleSignIn.instance.signOut(); } catch (_) { /* da igual: se cierra la de la app */ } }
    await auth.signOut();
    borrador = const Perfil();
  }

  bool get conClave => cuenta?.providerData.any((p) => p.providerId == 'password') ?? false;
  Future<bool> confirmaQuien(String clave) async {
    final u = cuenta!;
    if (conClave) { await _red(u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: clave))); return true; }
    final c = await _google();
    if (c == null) return false;
    await _red(u.reauthenticateWithCredential(c));
    return true;
  }

  /// Borra lo de la persona en todos sus clubes y después la cuenta. Los clubes que creó se borran completos.
  Future<void> borraCuenta() async {
    for (final cid in perfil?.clubes.keys.toList() ?? <String>[]) {
      try {
        final d = await _red(_c(cid).get());
        if (d.data()?['creador'] == uid) { await _borraClub(cid); } else { await _fuera(cid); }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
        await _red(_c(cid).collection('solicitudes').doc(uid).delete());
      }
    }
    final u = cuenta!;
    await _red(_u.delete());
    await _red(u.delete());
    await sale();
  }

  Future<void> _fuera(String cid) async {
    for (final a in (await _red(_c(cid).collection('actividades').get())).docs) { await a.reference.collection('respuestas').doc(uid).delete(); }
    await _red(_c(cid).collection('miembros').doc(uid).delete());
  }

  Future<void> _borraClub(String cid) async {
    final c = _c(cid), cod = (await _red(c.get())).data()?['cod'];
    for (final a in (await _red(c.collection('actividades').get())).docs) {
      for (final r in (await _red(a.reference.collection('respuestas').get())).docs) { await r.reference.delete(); }
      await a.reference.delete();
    }
    for (final s in ['horarios', 'solicitudes', 'miembros']) { for (final x in (await _red(c.collection(s).get())).docs) { await x.reference.delete(); } }
    if (cod is String && cod.isNotEmpty) await _codigos.doc(cod).delete();
    await _red(c.delete());
  }

  // ---- perfil y clubes ----
  Future<void> cambiaFicha(Perfil p) async {
    final b = db.batch()..update(_u, p.ficha);
    if (yoM != null) b.update(_c(_cid!).collection('miembros').doc(uid), p.ficha);
    await _red(b.commit());
  }

  Future<void> eligeClub(String? cid) => _red(_u.update({'act': cid}));

  Future<void> dejaClub() async {
    final cid = _cid!, n = Map.of(perfil!.clubes)..remove(cid);
    if (yoM != null) { await _fuera(cid); } else { await _red(_c(cid).collection('solicitudes').doc(uid).delete()); }
    await _red(_u.update({'clubes': n, 'act': n.isEmpty ? null : n.keys.first}));
  }

  Future<void> borraMiClub() async {
    final cid = _cid!, n = Map.of(perfil!.clubes)..remove(cid);
    await _borraClub(cid);
    await _red(_u.update({'clubes': n, 'act': n.isEmpty ? null : n.keys.first}));
  }

  static const _abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static String nuevoCodigo([Random? r]) { final x = r ?? Random.secure(); return [for (var i = 0; i < 6; i++) _abc[x.nextInt(_abc.length)]].join(); }
  static String limpia(String s) {
    final m = RegExp(r'unirse/([A-Za-z0-9-]+)').firstMatch(s);
    return (m?.group(1) ?? s).toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  }

  static String conGuion(String c) => c.length == 6 ? '${c.substring(0, 3)}-${c.substring(3)}' : c;
  Mapa _cod(String cid, String n, List<String> eq) => {'c': cid, 'n': n, 'eq': eq, 'vence': Timestamp.fromDate(ahora().add(const Duration(days: 7)))};

  Future<void> creaClub(String n, List<String> eq, Mezcla m, Uint8List? logo) async {
    final c = db.collection('clubs').doc(), cod = nuevoCodigo(), p = perfil!, b = db.batch();
    b.set(c, {'n': n, 'creador': uid, 'eq': eq, 'mez': m.mapa, 'logo': logo == null ? '' : base64Encode(logo), 'cod': cod, 'f': FieldValue.serverTimestamp()});
    b.set(c.collection('miembros').doc(uid), {...p.ficha, 'r': p.r, 'eq': eq, 'k': <String>[], 'f': FieldValue.serverTimestamp()});
    b.set(_codigos.doc(cod), _cod(c.id, n, eq));
    await _red(b.commit());
    await _red(_u.update({'clubes': {...p.clubes, c.id: n}, 'act': c.id}));
  }

  Future<void> cambiaColores(Mezcla m) => _red(_c(_cid!).update({'mez': m.mapa}));
  Future<void> cambiaLogo(Mezcla m, Uint8List? l) => _red(_c(_cid!).update({'mez': m.mapa, 'logo': l == null ? '' : base64Encode(l)}));

  Future<void> renuevaCodigo() async {
    final c = club!, n = nuevoCodigo(), b = db.batch();
    b.set(_codigos.doc(n), _cod(c.id, c.n, c.eq));
    b.update(_c(c.id), {'cod': n});
    if (c.cod.isNotEmpty) b.delete(_codigos.doc(c.cod));
    await _red(b.commit());
  }

  Future<DateTime?> venceCodigo() async { final d = await _red(_codigos.doc(club!.cod).get()); return (d.data()?['vence'] as Timestamp?)?.toDate(); }

  Future<Invitacion> buscaCodigo(String s) async {
    final c = limpia(s);
    if (c.length != 6) throw const Falla('El código tiene 6 letras y números, como ABC-234.');
    final d = await _red(_codigos.doc(c).get());
    if (!d.exists) throw const Falla('Ese código no existe o ya lo cambiaron. Pide el nuevo.');
    final i = Invitacion(c, d.data()!);
    if (i.vence == null || i.vence!.isBefore(ahora())) throw const Falla('Ese código venció. Pide uno nuevo a tu club.');
    if (perfil?.clubes.containsKey(i.club) ?? false) { await eligeClub(i.club); throw Falla('Ya estás en ${i.n}.'); }
    return i;
  }

  Future<void> pide(Invitacion i, String eq) async {
    final p = perfil!;
    await _red(_c(i.club).collection('solicitudes').doc(uid).set({...p.ficha, 'r': p.r, 'eqp': eq, 'cod': i.cod, 'est': 'pide', 'f': FieldValue.serverTimestamp()}));
    await _red(_u.update({'clubes': {...p.clubes, i.club: i.n}, 'act': i.club}));
  }

  // ---- a cargo del club ----
  Future<void> acepta(Solicitud s) {
    final c = _c(_cid!), b = db.batch();
    b.set(c.collection('miembros').doc(s.id), {'n': s.n, 'd': s.d, 'ps': s.ps, 'r': s.r, 'eq': [s.equipo], 'k': <String>[], 'f': FieldValue.serverTimestamp()});
    b.delete(c.collection('solicitudes').doc(s.id));
    return _red(b.commit());
  }

  Future<void> rechaza(Solicitud s) => _red(_c(_cid!).collection('solicitudes').doc(s.id).update({'est': 'no'}));
  Future<void> cambiaMiembro(Miembro m, List<String> k, List<String> eq) => _red(_c(_cid!).collection('miembros').doc(m.id).update({'k': k, 'eq': eq}));
  Future<void> quitaMiembro(Miembro m) => _red(_c(_cid!).collection('miembros').doc(m.id).delete());
  Future<void> guardaHorario(String eq, Horario h) => _red(_c(_cid!).collection('horarios').doc(eq).set(h.mapa));
  Future<void> borraHorario(String eq) => _red(_c(_cid!).collection('horarios').doc(eq).delete());
  Future<void> suspende(Practica p, bool s) => _red(_c(_cid!).collection('actividades').doc(p.id).set({'eq': p.eq, 'sus': s, 'f': FieldValue.serverTimestamp()}));
  Future<void> responde(Practica p, bool voy) => _red(_c(_cid!).collection('actividades').doc(p.id).collection('respuestas').doc(uid).set({'v': voy ? 'si' : 'no', 'f': FieldValue.serverTimestamp()}));

  @override
  void dispose() { _sa?.cancel(); _suelta(todo: true); super.dispose(); }
}

class Ses extends InheritedNotifier<Sesion> {
  const Ses({super.key, required Sesion s, required super.child}) : super(notifier: s);
  static Sesion of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Ses>()!.notifier!;
  static Sesion lee(BuildContext c) => c.getInheritedWidgetOfExactType<Ses>()!.notifier!;
}
