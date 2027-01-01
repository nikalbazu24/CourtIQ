import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:courtiq/acceso.dart';
import 'package:courtiq/datos.dart';
import 'package:courtiq/intro.dart';
import 'package:courtiq/logo.dart';
import 'package:courtiq/main.dart';
import 'package:courtiq/piezas.dart';
import 'package:courtiq/tema.dart';
import 'package:courtiq/version.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final reloj = DateTime(2027, 1, 4, 10); // lunes

Future<void> letras() async {
  for (final (f, l) in [('Lexend', ['Lexend-700', 'Lexend-800']), ('Figtree', ['Figtree-500', 'Figtree-700', 'Figtree-800'])]) {
    final x = FontLoader(f);
    for (final n in l) { x.addFont(rootBundle.load('assets/letras/$n.ttf')); }
    await x.load();
  }
}

/// Logo inventado para las pruebas: escudo rojo con franja dorada sobre blanco.
Future<Uint8List> logoDePrueba() async {
  final g = ui.PictureRecorder(), c = ui.Canvas(g);
  c.drawRect(const Rect.fromLTWH(0, 0, 500, 500), Paint()..color = blanco);
  c.drawCircle(const Offset(250, 250), 190, Paint()..color = const Color(0xFFC8102E));
  c.drawRect(const Rect.fromLTWH(110, 210, 280, 80), Paint()..color = const Color(0xFFF2B705));
  final i = await g.endRecording().toImage(500, 500);
  return (await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<FakeFirebaseFirestore> clubArmado({Uint8List? logo, int gente = 9}) async {
  final f = FakeFirebaseFirestore(), c = f.collection('clubs').doc('c1');
  final s = Sesion(MockFirebaseAuth(), f);
  await c.set({'n': 'Halcones', 'creador': 'cre', 'eq': ['Adulto'], 'mez': {'a': '#C8102E', 'b': '#F2B705', 'k': 'deg'}, 'logo': logo == null ? '' : base64Encode(logo), 'cod': 'ABC234'});
  await f.collection('codigos').doc('ABC234').set({'c': 'c1', 'n': 'Halcones', 'eq': ['Adulto'], 'vence': Timestamp.fromDate(reloj.add(const Duration(days: 6)))});
  const n = ['Nico', 'Cata', 'Benja', 'Mati', 'Javi', 'Pau', 'Seba', 'Anto', 'Dani'];
  for (var i = 0; i < gente; i++) {
    final m = {'n': n[i], 'd': '${4 + i * 3}', 'ps': [posiciones[i % 5]], 'r': 'jug', 'eq': ['Adulto'], 'k': <String>[]};
    await c.collection('miembros').doc(i == 0 ? 'cre' : 'm$i').set(m);
    if (i > 0 && i < 6) await c.collection('actividades').doc('Adulto_20270104').collection('respuestas').doc('m$i').set({'v': i == 5 ? 'no' : 'si'});
  }
  await f.collection('users').doc('cre').set({'n': 'Nico', 'd': '4', 'ps': ['Base'], 'r': 'jug', 'edad': 'adulto', 'clubes': {'c1': 'Halcones'}, 'act': 'c1'});
  await c.collection('horarios').doc('Adulto').set(Horario(dias: const {0: (1230, 90), 2: (1260, 75)}, lug: 'Gimnasio Municipal', desde: DateTime(2027, 1, 4)).mapa);
  await c.collection('solicitudes').doc('v1').set({'n': 'Vale', 'd': '11', 'ps': ['Alero', 'Escolta'], 'r': 'jug', 'eqp': 'Adulto', 'cod': 'ABC234', 'est': 'pide'});
  s.dispose();
  return f;
}

void main() {
  setUpAll(letras);

  Future<void> espera(WidgetTester t, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 250));
    }
  }

  Future<Sesion> abreApp(WidgetTester t, FakeFirebaseFirestore f, {String? uid, bool quieto = true, ThemeMode modo = ThemeMode.light, double letra = 1}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: quieto);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final s = Sesion(MockFirebaseAuth(signedIn: uid != null, mockUser: MockUser(uid: uid ?? 'nuevo', email: 'persona@ejemplo.cl')), f, reloj: () => reloj, avisaError: (e, s) => fail('Error no esperado: $e\n$s'))..modo = modo;
    addTearDown(s.dispose);
    await t.pumpWidget(CourtIQ(s));
    await (quieto ? espera(t) : espera(t, 2));
    return s;
  }

  Future<void> captura(WidgetTester t, String n) async {
    await espera(t, 3);
    await expectLater(find.byType(CourtIQ), matchesGoldenFile('capturas/$n.png'));
  }

  Future<void> toca(WidgetTester t, String s) async {
    final x = find.text(s).hitTestable();
    if (x.evaluate().isEmpty) {
      await t.scrollUntilVisible(find.text(s), 160, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pump();
    }
    await t.tap(find.text(s).hitTestable().last);
    await espera(t);
  }

  Future<void> volver(WidgetTester t) async {
    final l = find.byWidgetPredicate((w) => w is BotonRedondo && w.nombre == 'Volver');
    await t.scrollUntilVisible(l.last, -200, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.tap(l.hitTestable().last);
    await espera(t);
  }

  Future<void> escribe(WidgetTester t, String campo, String s) async {
    final x = find.descendant(of: find.ancestor(of: find.text(campo), matching: find.byType(Campo)), matching: find.byType(TextField));
    await t.ensureVisible(x);
    await t.enterText(x, s);
    await t.pump();
  }

  group('cuentas', () {
    test('las prácticas salen del horario', () {
      final h = Horario(dias: const {0: (1230, 90), 2: (1260, 75)}, desde: DateTime(2027, 1, 4));
      final l = proximas({'Adulto': h}, ['Adulto'], reloj);
      expect(l.length, 8);
      expect(l.first.id, 'Adulto_20270104');
      expect(l.first.horas, '20:30 a 22:00');
      expect(h.resumen, 'Lun 20:30, Mié 21:00');
      expect(proximas({'A': h.con(rep: 'dos')}, ['A'], reloj).map((x) => x.ini.day), [4, 6, 18, 20]);
      expect(proximas({'A': h.con(rep: 'una')}, ['A'], reloj).length, 2);
      expect(proximas({'A': h}, ['A'], DateTime(2027, 1, 4, 21, 59)).first.ini.day, 4);
      expect(proximas({'A': h}, ['A'], DateTime(2027, 1, 4, 22, 1)).first.ini.day, 6);
      expect(Horario.de(h.mapa).resumen, h.resumen);
    });
    test('códigos', () {
      expect(Sesion.limpia('courtiq://unirse/abc234'), 'ABC234');
      expect(Sesion.limpia(' abc-234 '), 'ABC234');
      expect(Enlaces.saca('courtiq://unirse/ABC234'), 'ABC234');
      expect(Enlaces.saca('/'), null);
      for (var i = 0; i < 200; i++) { expect(Sesion.nuevoCodigo(), matches(RegExp(r'^[A-HJKMNP-Z2-9]{6}$'))); }
    });
    test('máximo 3 posiciones', () {
      expect(eligePos(['Base', 'Alero'], 'Pívot'), ['Base', 'Alero', 'Pívot']);
      expect(eligePos(['Base', 'Alero', 'Pívot'], 'Escolta'), null);
      expect(eligePos(['Base', 'Alero', 'Pívot'], 'Alero'), ['Base', 'Pívot']);
    });
    test('versiones', () { expect(masNueva('v0.10.0', '0.9.9'), true); expect(masNueva('v0.1.0', '0.1.0'), false); });
    test('todas las mezclas se leen', () {
      for (final (_, a) in tintes) { for (final (_, b) in tintes) { if (a == b) continue; for (final k in ['deg', 'mit', 'fra', 'rib']) { for (final n in [true, false]) {
        final t = Tono.de(Mezcla(a, b, k), n);
        expect(contraste(t.acento, blanco), greaterThan(4.5), reason: '$a $b');
        expect(contraste(t.enlace, t.fondo), greaterThan(4.5), reason: '$a $b');
        expect(contraste(t.tinta, t.g1), greaterThan(4.5), reason: '$a $b');
      } } } }
    });
  });

  testWidgets('el logo pierde el fondo y entrega sus colores', (t) async {
    await t.runAsync(() async {
      final l = await armaLogo(await abreLogo(await logoDePrueba()), const EncuadreLogo());
      expect(l.cuenta.puede, true);
      expect(l.cuenta.puntos[3], 0, reason: 'la esquina queda transparente');
      expect(l.cuenta.puntos[(192 * 384 + 192) * 4 + 3], 255);
      expect(l.fin!.length, lessThan(500000));
      expect({l.cuenta.a, l.cuenta.b}, {'#C8102E', '#F2B705'});
      await expectLater(abreLogo(Uint8List.fromList([1, 2, 3])), throwsA(isA<ErrorLogo>()));
    });
  });

  testWidgets('crear cuenta, club y horario', (t) async {
    final f = FakeFirebaseFirestore();
    final s = await abreApp(t, f);
    await captura(t, '01_portada');
    await toca(t, 'Empezar');
    await captura(t, '02_soy');
    await toca(t, 'Continuar');
    await escribe(t, 'Nombre deportivo', 'Nico');
    await captura(t, '03_nombre');
    await toca(t, 'Continuar');
    await toca(t, 'Base');
    await toca(t, 'Alero');
    await escribe(t, 'Número de camiseta', '8');
    await captura(t, '04_numero');
    await toca(t, 'Continuar');
    await toca(t, 'Continuar');
    expect(find.text('Elige una opción para seguir.'), findsOneWidget);
    await toca(t, '18 o más');
    await toca(t, 'Continuar');
    await captura(t, '05_cuenta');
    await toca(t, 'Usar correo y clave');
    await escribe(t, 'Correo', 'nico@ejemplo.cl');
    await escribe(t, 'Clave', 'clave-de-prueba');
    await toca(t, 'Crear mi cuenta');
    expect(s.fase, Fase.sinClub);
    expect(s.perfil!.ps, ['Base', 'Alero']);
    await captura(t, '06_sin_club');
    await toca(t, 'Crear mi club');
    await escribe(t, 'Nombre del club', 'Halcones');
    await captura(t, '07_crear_club');
    await t.drag(find.byType(ListView).last, const Offset(0, -520));
    await captura(t, '08_colores');
    await toca(t, 'Crear club');
    expect(s.fase, Fase.dentro);
    expect(s.esCreador, true);
    await captura(t, '09_club_nuevo');
    await toca(t, 'Invita a tu equipo');
    await captura(t, '10_acceso');
    await volver(t);
  });

  testWidgets('pedir entrar y ser aceptado', (t) async {
    final f = (await t.runAsync(clubArmado))!;
    await f.collection('users').doc('otro').set({'n': 'Rena', 'd': '23', 'ps': ['Pívot'], 'r': 'jug', 'edad': 'adulto', 'clubes': <String, String>{}, 'act': null});
    final s = await abreApp(t, f, uid: 'otro');
    expect(s.fase, Fase.sinClub);
    await toca(t, 'Tengo un código');
    await escribe(t, 'O escribe el código', 'xyz999');
    await toca(t, 'Buscar mi club');
    expect(find.textContaining('no existe'), findsOneWidget);
    await escribe(t, 'O escribe el código', 'abc-234');
    await captura(t, '11_codigo');
    await toca(t, 'Buscar mi club');
    await captura(t, '12_invitado');
    await toca(t, 'Pedir entrar');
    expect(s.fase, Fase.espera);
    await captura(t, '13_espera');
    final cre = Sesion(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'cre')), f, reloj: () => reloj);
    addTearDown(cre.dispose);
    await espera(t);
    expect(cre.solicitudes.map((x) => x.n), containsAll(['Rena', 'Vale']));
    await cre.acepta(cre.solicitudes.firstWhere((x) => x.n == 'Rena'));
    await espera(t, 12);
    expect(s.fase, Fase.dentro);
    expect(s.esCreador, false);
    expect(s.gestiona, false);
    expect(find.text('Gestión'), findsNothing);
    await captura(t, '14_dentro');
    await toca(t, 'Voy');
    expect(s.asis['Adulto_20270104']!.r['otro'], 'si');
    await captura(t, '15_voy');
    await cre.cambiaMiembro(cre.miembros.firstWhere((m) => m.id == 'otro'), ['agenda'], ['Adulto']);
    await espera(t);
    expect(find.text('Gestión'), findsOneWidget);
    await cre.quitaMiembro(cre.miembros.firstWhere((m) => m.id == 'otro'));
    await espera(t, 12);
    expect(s.fase, Fase.sinClub);
  });

  testWidgets('el creador por dentro', (t) async {
    final f = (await t.runAsync(clubArmado))!;
    final s = await abreApp(t, f, uid: 'cre');
    await captura(t, '20_inicio');
    await toca(t, 'Equipo');
    await captura(t, '21_equipo');
    await toca(t, 'Gestión');
    await captura(t, '22_gestion');
    await toca(t, 'Prácticas');
    await captura(t, '23_horario');
    await toca(t, 'Guardar horario');
    await toca(t, 'Entrar al club');
    await captura(t, '24_solicitudes');
    await toca(t, 'Aceptar');
    await captura(t, '24b_aceptada');
    expect(s.miembros.any((m) => m.n == 'Vale'), true);
    expect(s.solicitudes, isEmpty);
    await volver(t);
    await toca(t, 'Permisos');
    await captura(t, '25_permisos');
    await toca(t, 'Cata');
    await captura(t, '26_permisos_de');
    await toca(t, 'Invitar gente');
    await toca(t, 'Guardar');
    expect(s.miembros.firstWhere((m) => m.n == 'Cata').k, ['miem']);
    await espera(t, 14); // que se vaya el aviso
  });

  testWidgets('de noche, y con letra grande', (t) async {
    final f = (await t.runAsync(() async => clubArmado(logo: (await armaLogo(await abreLogo(await logoDePrueba()), const EncuadreLogo())).fin)))!;
    await abreApp(t, f, uid: 'cre', modo: ThemeMode.dark);
    await captura(t, '30_noche');
    await toca(t, 'Perfil');
    await captura(t, '31_perfil_noche');
    await toca(t, 'Gestión');
    await toca(t, 'Logo y colores');
    await captura(t, '34_logo_noche');
  });
  testWidgets('letra grande', (t) async {
    final f = (await t.runAsync(clubArmado))!;
    await abreApp(t, f, uid: 'cre', letra: 1.6);
    await captura(t, '32_letra_grande');
    await toca(t, 'Equipo');
    await captura(t, '33_letra_grande_equipo');
  });

  testWidgets('borrar la cuenta no deja nada de la persona', (t) async {
    final f = (await t.runAsync(clubArmado))!;
    final s = await abreApp(t, f, uid: 'cre');
    await t.runAsync(s.borraMiClub);
    await espera(t, 12);
    expect((await f.collection('clubs').get()).docs, isEmpty);
    expect((await f.collection('codigos').get()).docs, isEmpty);
    expect((await f.collectionGroup('miembros').get()).docs, isEmpty);
    expect((await f.collectionGroup('respuestas').get()).docs, isEmpty);
    expect(s.fase, Fase.sinClub);
  });

  testWidgets('la portada se mueve cuadro a cuadro', (t) async {
    Portada.vista = false;
    await abreApp(t, FakeFirebaseFirestore(), quieto: false);
    for (var i = 0; i < 6; i++) {
      for (var j = 0; j < 8; j++) { await t.pump(const Duration(milliseconds: 50)); }
      await expectLater(find.byType(CourtIQ), matchesGoldenFile('capturas/intro_$i.png'));
    }
  });
  test('está el dibujo de la cancha', () => expect(File('assets/dibujos/cancha.svg').existsSync(), true));
}
