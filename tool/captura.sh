#!/bin/bash
# Captura la pantalla del móvil SOLO si AppRol está en primer plano.
# Uso: tool/captura.sh nombre
top=$(adb shell dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity" | head -1)
case "$top" in
  *com.grevenil.approl*) adb exec-out screencap -p > "docs/maquetas/movil/$1.png" && echo "ok $1" ;;
  *) echo "NO es AppRol: no capturo" ;;
esac
