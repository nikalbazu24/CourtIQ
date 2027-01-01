// Prueba las reglas del servidor: quien puede y quien no puede hacer cada cosa.
import { test, before, beforeEach, after } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds as si, assertFails as no } from '@firebase/rules-unit-testing';
import { doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, collection, query, where, writeBatch, Timestamp, serverTimestamp } from 'firebase/firestore';

let e;
const de = (u) => (u ? e.authenticatedContext(u) : e.unauthenticatedContext()).firestore();
const F = (n) => ({ n, d: '7', ps: ['Base'] }), en7 = () => Timestamp.fromMillis(Date.now() + 7 * 864e5);
const U = (n, o = {}) => ({ ...F(n), r: 'jug', edad: 'adulto', clubes: {}, act: null, f: serverTimestamp(), ...o });
const C = (u, o = {}) => ({ n: 'Halcones', creador: u, eq: ['Adulto', 'U15'], mez: { a: '#112233', b: '#445566', k: 'deg' }, logo: '', cod: 'ABC234', f: serverTimestamp(), ...o });
const M = (n, o = {}) => ({ ...F(n), r: 'jug', eq: ['Adulto'], k: [], f: serverTimestamp(), ...o });
const P = (n, o = {}) => ({ ...F(n), r: 'jug', eqp: 'Adulto', cod: 'ABC234', est: 'pide', f: serverTimestamp(), ...o });
const nace = (db, u, id = 'c1', cod = 'ABC234') => { const b = writeBatch(db); b.set(doc(db, 'clubs', id), C(u, { cod })); b.set(doc(db, 'clubs', id, 'miembros', u), M('Cre', { eq: ['Adulto', 'U15'] })); b.set(doc(db, 'codigos', cod), { c: id, n: 'Halcones', eq: ['Adulto', 'U15'], vence: en7() }); return b.commit(); };

before(async () => { e = await initializeTestEnvironment({ projectId: 'demo-courtiq', firestore: { rules: readFileSync('../../firestore.rules', 'utf8') } }); });
after(() => e.cleanup());
beforeEach(async () => {
  await e.clearFirestore();
  for (const u of ['cre', 'ana', 'beto', 'ext']) await setDoc(doc(de(u), 'users', u), U(u));
  await setDoc(doc(de('chico'), 'users', 'chico'), U('chico', { edad: 'menor' }));
  await nace(de('cre'), 'cre');
  await e.withSecurityRulesDisabled(async (x) => { const d = x.firestore(); await setDoc(doc(d, 'clubs/c1/miembros/ana'), M('ana')); await setDoc(doc(d, 'clubs/c1/miembros/beto'), M('beto', { k: ['agenda', 'miem', 'ajus'] })); await setDoc(doc(d, 'codigos/VIEJ22'), { c: 'c1', n: 'Halcones', eq: ['Adulto'], vence: Timestamp.fromMillis(Date.now() - 1000) }); });
});

test('perfil: cada persona solo ve y cambia el suyo', async () => {
  await si(getDoc(doc(de('ana'), 'users/ana')));
  await no(getDoc(doc(de('cre'), 'users/ana')));
  await no(getDoc(doc(de(null), 'users/ana')));
  await no(updateDoc(doc(de('cre'), 'users/ana'), { n: 'x' }));
  await no(updateDoc(doc(de('ana'), 'users/ana'), { ps: ['Base', 'Alero', 'Pívot', 'Escolta'] }));
  await no(updateDoc(doc(de('ana'), 'users/ana'), { n: 'un nombre demasiado largo' }));
  await si(updateDoc(doc(de('ana'), 'users/ana'), { ps: ['Base', 'Ala-pívot', 'Pívot'], d: '00' }));
});
test('crear club: cualquiera mayor de edad, a su nombre', async () => {
  await si(nace(de('ext'), 'ext', 'c2', 'XYZ234'));
  await no(nace(de('ext'), 'ana', 'c3', 'XYZ235'));
  await no(nace(de('chico'), 'chico', 'c4', 'XYZ236'));
  await no(nace(de('ext'), 'ext', 'c5', 'ABC234'));
});
test('quien no es del club no ve nada adentro', async () => {
  for (const r of ['clubs/c1', 'clubs/c1/miembros/ana', 'clubs/c1/horarios/Adulto', 'clubs/c1/actividades/x']) { await no(getDoc(doc(de('ext'), r))); await no(getDoc(doc(de(null), r))); }
  await no(getDocs(collection(de('ext'), 'clubs/c1/miembros')));
  await no(getDocs(collection(de('ext'), 'clubs')));
  await si(getDoc(doc(de('ext'), 'clubs/c1/miembros/ext')));
  await si(getDoc(doc(de('ana'), 'clubs/c1')));
  await si(getDocs(collection(de('ana'), 'clubs/c1/miembros')));
});
test('codigos: se leen de a uno, nadie los lista, solo el creador los cambia', async () => {
  await si(getDoc(doc(de('ext'), 'codigos/ABC234')));
  await no(getDoc(doc(de(null), 'codigos/ABC234')));
  await no(getDocs(collection(de('ext'), 'codigos')));
  await no(setDoc(doc(de('beto'), 'codigos/NUE234'), { c: 'c1', n: 'Halcones', eq: ['Adulto'], vence: en7() }));
  await no(deleteDoc(doc(de('beto'), 'codigos/ABC234')));
  const d = de('cre'), b = writeBatch(d); b.set(doc(d, 'codigos/NUE234'), { c: 'c1', n: 'Halcones', eq: ['Adulto'], vence: en7() }); b.update(doc(d, 'clubs/c1'), { cod: 'NUE234' }); b.delete(doc(d, 'codigos/ABC234')); await si(b.commit());
});
test('pedir entrar: con codigo vigente y siendo mayor de edad', async () => {
  const d = de('ext'), r = doc(d, 'clubs/c1/solicitudes/ext');
  await no(setDoc(r, P('ext', { cod: 'NOHAY2' }))); await no(setDoc(r, P('ext', { cod: 'VIEJ22' }))); await no(setDoc(r, P('ext', { eqp: 'U17' }))); await no(setDoc(r, P('ext', { est: 'no' })));
  await no(setDoc(doc(d, 'clubs/c1/solicitudes/ana'), P('ana')));
  await no(setDoc(doc(de('chico'), 'clubs/c1/solicitudes/chico'), P('chico')));
  await si(setDoc(r, P('ext'))); await si(getDoc(r));
  await no(getDoc(doc(de('ana'), 'clubs/c1/solicitudes/ext'))); await no(getDoc(doc(de('beto'), 'clubs/c1/solicitudes/ext')));
  await si(getDocs(query(collection(de('cre'), 'clubs/c1/solicitudes'), where('est', '==', 'pide'))));
  await si(deleteDoc(r));
});
const acepta = (u, x, o = {}) => { const d = de(u), b = writeBatch(d); b.set(doc(d, 'clubs/c1/miembros', x), M(x, o)); b.delete(doc(d, 'clubs/c1/solicitudes', x)); return b.commit(); };
test('solo el creador acepta, y solo a quien pidio', async () => {
  await no(acepta('cre', 'ext'));
  await setDoc(doc(de('ext'), 'clubs/c1/solicitudes/ext'), P('ext'));
  await no(setDoc(doc(de('ext'), 'clubs/c1/miembros/ext'), M('ext')));
  await no(acepta('beto', 'ext')); await no(acepta('ana', 'ext')); await no(acepta('cre', 'ext', { eq: ['U15'] }));
  await si(acepta('cre', 'ext'));
  await si(getDoc(doc(de('ext'), 'clubs/c1')));
});
test('rechazado: no puede aceptarse solo, pero puede volver a pedir', async () => {
  const r = doc(de('ext'), 'clubs/c1/solicitudes/ext'); await setDoc(r, P('ext'));
  await no(updateDoc(doc(de('beto'), 'clubs/c1/solicitudes/ext'), { est: 'no' }));
  await si(updateDoc(doc(de('cre'), 'clubs/c1/solicitudes/ext'), { est: 'no' }));
  await no(acepta('cre', 'ext')); await si(setDoc(r, P('ext')));
});
test('logo solo del creador; colores tambien con la llave', async () => {
  const mez = { a: '#000000', b: '#FFFFFF', k: 'mit' };
  await si(updateDoc(doc(de('cre'), 'clubs/c1'), { logo: 'AAAA', mez }));
  await si(updateDoc(doc(de('beto'), 'clubs/c1'), { mez }));
  await no(updateDoc(doc(de('beto'), 'clubs/c1'), { logo: 'BBBB' })); await no(updateDoc(doc(de('beto'), 'clubs/c1'), { mez, logo: 'BBBB' }));
  await no(updateDoc(doc(de('ana'), 'clubs/c1'), { mez })); await no(updateDoc(doc(de('beto'), 'clubs/c1'), { creador: 'beto' })); await no(updateDoc(doc(de('cre'), 'clubs/c1'), { creador: 'ana' }));
  await no(updateDoc(doc(de('cre'), 'clubs/c1'), { logo: 'A'.repeat(700001) }));
});
test('permisos: nadie se los da solo', async () => {
  await no(updateDoc(doc(de('ana'), 'clubs/c1/miembros/ana'), { k: ['agenda'] })); await no(updateDoc(doc(de('beto'), 'clubs/c1/miembros/ana'), { k: ['agenda'] }));
  await no(updateDoc(doc(de('ana'), 'clubs/c1/miembros/ana'), { r: 'pro' })); await no(updateDoc(doc(de('cre'), 'clubs/c1/miembros/ana'), { k: ['inventada'] }));
  await si(updateDoc(doc(de('cre'), 'clubs/c1/miembros/ana'), { k: ['agenda'], eq: ['U15'] })); await si(updateDoc(doc(de('ana'), 'clubs/c1/miembros/ana'), F('Anita')));
  await no(deleteDoc(doc(de('beto'), 'clubs/c1/miembros/ana'))); await si(deleteDoc(doc(de('ana'), 'clubs/c1/miembros/ana'))); await si(deleteDoc(doc(de('cre'), 'clubs/c1/miembros/beto')));
});
test('practicas: con la llave; cada uno responde por si mismo', async () => {
  const H = { dias: { 0: { h: 1230, d: 90 } }, rep: 'semana', lug: 'Gimnasio', desde: '2027-01-04' }, A = { eq: 'Adulto', sus: true, f: serverTimestamp() }, R = { v: 'si', f: serverTimestamp() };
  await no(setDoc(doc(de('ana'), 'clubs/c1/horarios/Adulto'), H)); await si(setDoc(doc(de('beto'), 'clubs/c1/horarios/Adulto'), H)); await si(getDocs(collection(de('ana'), 'clubs/c1/horarios')));
  await no(setDoc(doc(de('ana'), 'clubs/c1/actividades/a1'), A)); await si(setDoc(doc(de('cre'), 'clubs/c1/actividades/a1'), A));
  await si(setDoc(doc(de('ana'), 'clubs/c1/actividades/a1/respuestas/ana'), R)); await no(setDoc(doc(de('ana'), 'clubs/c1/actividades/a1/respuestas/beto'), R)); await no(setDoc(doc(de('cre'), 'clubs/c1/actividades/a1/respuestas/ana'), R));
  await no(setDoc(doc(de('ana'), 'clubs/c1/actividades/a1/respuestas/ana'), { ...R, motivo: 'x' })); await no(setDoc(doc(de('ext'), 'clubs/c1/actividades/a1/respuestas/ext'), R)); await si(getDocs(collection(de('ana'), 'clubs/c1/actividades/a1/respuestas')));
});
test('borrar el club: solo el creador', async () => {
  await no(deleteDoc(doc(de('beto'), 'clubs/c1'))); await si(deleteDoc(doc(de('cre'), 'codigos/ABC234'))); await si(deleteDoc(doc(de('cre'), 'clubs/c1/miembros/cre'))); await si(deleteDoc(doc(de('cre'), 'clubs/c1')));
});
