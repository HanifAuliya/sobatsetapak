#!/usr/bin/env bash
# Memasang APK rilis di emulator, membukanya, dan mencoba pembaca nota.
# Pakai: tool/uji_rilis.sh <folder berisi app.apk dan scan.apk> <folder hasil>
set -uo pipefail
apk=$1 hasil=$2 id=id.sobatsetapak.app
mkdir -p "$hasil"
gagal=0

adb install -r "$apk/app.apk" || exit 1
adb logcat -c
adb shell am start -W -n $id/id.sobatsetapak.sobat_setapak.MainActivity
adb exec-out screencap -p > "$hasil/buka-1.png"
sleep 1
adb exec-out screencap -p > "$hasil/buka-2.png"
sleep 12
adb exec-out screencap -p > "$hasil/buka-3.png"
adb logcat -d > "$hasil/logcat-buka.txt"
adb shell pidof $id > /dev/null || { echo "GAGAL: aplikasi mati setelah dibuka"; gagal=1; }
grep -E "FATAL EXCEPTION|Unhandled Exception" "$hasil/logcat-buka.txt" && gagal=1

adb install -r "$apk/scan.apk" || exit 1
adb shell pm grant $id android.permission.CAMERA
adb logcat -c
adb shell am start -W -n $id/id.sobatsetapak.sobat_setapak.MainActivity
for _ in $(seq 1 30); do
  adb logcat -d | grep UJI_KAMERA && break
  sleep 2
done
adb logcat -d > "$hasil/logcat-scan.txt"
grep "UJI_SCAN" "$hasil/logcat-scan.txt" | grep -q "83.500" || { echo "GAGAL: nota tidak terbaca"; gagal=1; }
grep "UJI_KAMERA" "$hasil/logcat-scan.txt" | grep -q "byte" || { echo "GAGAL: kamera tidak bisa memotret"; gagal=1; }
exit $gagal
