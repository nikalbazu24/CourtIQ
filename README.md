# CourtIQ

App de básquetbol para clubes, en Android e iPhone. Una sola base de código en Flutter.

- `lib/`: la app. `datos.dart` habla con el servidor; `acceso.dart`, `club.dart` e `inicio.dart` son las pantallas.
- `firestore.rules`: quién puede ver y cambiar cada cosa. Se pegan en Firebase, pestaña Reglas.
- `test/`: pruebas de la app y de las reglas, solo con personas inventadas.
- `.github/workflows/android.yml`: revisa, prueba, arma el APK, lo abre en un Android y lo publica en Releases cuando cambia la versión de `pubspec.yaml`.

Secretos de Actions: `GOOGLE_SERVICES` (google-services.json) y `FIRMA` (almacén de firma en base64). No se guardan en el repositorio.
