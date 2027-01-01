#!/usr/bin/env bash
# Instala el APK, lo abre, recorre las primeras pantallas y revisa que siga vivo.
set -x
mkdir -p salida
adb install -r CourtIQ-*.apk | tee salida/instalar.txt
grep -q Success salida/instalar.txt || exit 1
adb logcat -c
adb shell am start -W -n cl.courtiq.app/.MainActivity | tee salida/abrir.txt
foto() { adb exec-out screencap -p > "salida/$1.png"; }
toca() { # toca lo que diga el texto
  adb shell uiautomator dump /sdcard/v.xml >/dev/null 2>&1; adb pull /sdcard/v.xml salida/v.xml >/dev/null 2>&1
  p=$(python3 - "$1" <<'P'
import re,sys
s=open('salida/v.xml',encoding='utf8').read()
for m in re.finditer(r'<node [^>]*>',s):
    if re.search(r'(text|content-desc)="%s"'%re.escape(sys.argv[1]),m[0]):
        a=[int(x) for x in re.findall(r'\d+',re.search(r'bounds="([^"]*)"',m[0])[1])];print((a[0]+a[2])//2,(a[1]+a[3])//2);break
P
)
  [ -n "$p" ] && adb shell input tap $p || echo "No esta: $1" | tee -a salida/falta.txt
}
sleep 4; foto 1_intro; sleep 16; foto 2_portada
toca Empezar; sleep 5; foto 3_soy
toca Continuar; sleep 5; foto 4_nombre
adb shell input keyevent 4; sleep 2; adb shell input keyevent 4; sleep 3
toca "Ya tengo cuenta"; sleep 5; foto 5_entrar
# Enlace de invitacion, como lo abre la camara del telefono
adb shell am start -W -a android.intent.action.VIEW -d "courtiq://unirse/ABC234" cl.courtiq.app; sleep 4; foto 6_enlace
adb logcat -d > salida/registro.txt
adb shell pidof cl.courtiq.app | tee salida/vivo.txt
grep -nE "FATAL EXCEPTION|E flutter|Unhandled" salida/registro.txt && exit 1
[ -s salida/vivo.txt ] && [ ! -e salida/falta.txt ]
