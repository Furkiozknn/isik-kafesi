#!/bin/bash
# Ortak kilidi alir, Godot'u tek sefer calistirir, kilidi her durumda birakir.
# Kullanim: tools/kos.sh <zaman_asimi_sn> <godot argumanlari...>
cd "$(dirname "$0")/.." || exit 1
KILIT='D:\Claude Code\oyunlar\_ortak\kilit.ps1'
r=$(powershell -NoProfile -ExecutionPolicy Bypass -File "$KILIT" al akvaryum | tr -d '\r')
echo "$r"
case "$r" in ALINDI*) ;; *) exit 9 ;; esac
trap 'powershell -NoProfile -ExecutionPolicy Bypass -File "$KILIT" birak akvaryum | tr -d "\r"' EXIT
t=$1; shift
timeout -k 5 "$t" godot --path . "$@" > tools/son.log 2>&1
echo "cikis=$?"
tr -d '\r' < tools/son.log | grep -v -E '^\s*$' | grep -E "${KOS_FILTRE:-.}" | ${KOS_KES:-tail} -n "${KOS_SATIR:-50}"
