#!/usr/bin/env bash
# Install NeonWhite.apk + data pack on this device (root) or over adb.
# Usage: scripts/install.sh [NeonWhite.apk] [NeonWhite-data dir]
set -euo pipefail

PKG=org.nx2a.t0100b9201406a000
APK="${1:-/sdcard/Download/NeonWhite-port/NeonWhite.apk}"
DATA="${2:-/sdcard/NeonWhite-data}"
DEST="/sdcard/Android/data/$PKG/files"

adb_ready() { command -v adb >/dev/null 2>&1 && [ -n "$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device"')" ]; }

if adb_ready; then
  adb install -r "$APK"
  adb shell "am force-stop $PKG; mkdir -p '$DEST'"
  adb push "$DATA/." "$DEST/"
  adb shell "appops set $PKG MANAGE_EXTERNAL_STORAGE allow" >/dev/null 2>&1 || true
  adb shell "am start -n $PKG/android.app.NativeActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER"
elif command -v su >/dev/null 2>&1; then
  su -c "pm install -r '$APK'"
  su -c "am force-stop $PKG; mkdir -p '$DEST'; cp -a '$DATA/.' '$DEST/'"
  su -c "appops set $PKG MANAGE_EXTERNAL_STORAGE allow" >/dev/null 2>&1 || true
  su -c "am start -n $PKG/android.app.NativeActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER"
else
  echo "error: no adb device and no su available" >&2
  exit 1
fi
