#!/usr/bin/env bash
# Memastikan alarm yang tersimpan benar-benar bunyi lewat AlarmManager saat layar mati.
# Butuh emulator dengan akses root dan APK debug.
set -euo pipefail
P=id.sobatsetapak.app
K=id.sobatsetapak.sobat_setapak
HASIL=${1:-hasil}
mkdir -p "$HASIL"

adb root >/dev/null; sleep 3; adb wait-for-device
adb install -r build/app/outputs/flutter-apk/app-debug.apk
if [ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" -ge 33 ]; then
  adb shell pm grant $P android.permission.POST_NOTIFICATIONS
fi
adb logcat -c
adb shell am start -W -n $P/$K.MainActivity
sleep 12
adb exec-out screencap -p > "$HASIL/buka.png"
adb shell pidof $P >/dev/null || { echo "Aplikasi berhenti saat dibuka"; adb logcat -d -b crash; exit 1; }
adb shell input keyevent HOME
sleep 1
sleep 2
# Dimatikan paksa supaya pengaturan lama di memori tidak menimpa berkas yang ditaruh di bawah.
PID=$(adb shell pidof $P | tr -d '\r' || true)
[ -z "$PID" ] || adb shell kill -9 $PID
sleep 1

DETIK=$(adb shell date +%s | tr -d '\r')
AT=$(( (DETIK + 40) * 1000 ))
# Azan Subuh diuji di satu versi Android, azan biasa di versi lainnya.
if [ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" = 35 ]; then
  WAKTU=0 NAMA=Subuh PANJANG=222
else
  WAKTU=3 NAMA=Maghrib PANJANG=194
fi
cat > /tmp/alarm.xml <<X
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map><string name="daftar">[{&quot;at&quot;:$AT,&quot;tanggal&quot;:&quot;2026-12-24&quot;,&quot;waktu&quot;:$WAKTU,&quot;nama&quot;:&quot;$NAMA&quot;,&quot;jam&quot;:&quot;18.17&quot;,&quot;jenis&quot;:&quot;masuk&quot;,&quot;suara&quot;:&quot;azan&quot;,&quot;isi&quot;:&quot;Waktunya sholat $NAMA&quot;}]</string></map>
X
DIR=/data/data/$P/shared_prefs
adb shell mkdir -p $DIR
adb push /tmp/alarm.xml $DIR/alarm_sholat.xml
adb shell "chown -R \$(stat -c %u:%g /data/data/$P) $DIR; chmod 660 $DIR/alarm_sholat.xml; restorecon -R $DIR"
adb shell am broadcast -a android.intent.action.MY_PACKAGE_REPLACED -n $P/$K.PulihReceiver
sleep 3
adb shell dumpsys alarm > "$HASIL/terpasang.txt"
grep -q "tag=\*walarm\*:alarm.0" "$HASIL/terpasang.txt" || {
  echo "GAGAL: alarm tidak terpasang"; adb shell cat $DIR/alarm_sholat.xml; adb logcat -d | grep -iE "$P|AndroidRuntime" | tail -60; exit 1; }
adb shell input keyevent SLEEP
# Emulator yang sibuk bisa telat beberapa detik, jadi ditunggu sampai bunyi dan telatnya dicatat.
# Lebih dari 30 detik tetap dianggap gagal.
while :; do
  adb shell dumpsys activity services $P > "$HASIL/layanan.txt"
  TELAT=$(( $(adb shell date +%s | tr -d '\r') - AT / 1000 ))
  if grep -q "isForeground=true" "$HASIL/layanan.txt" || [ $TELAT -gt 30 ]; then break; fi
  sleep 1
done
echo "Selisih dari jadwal: $TELAT detik" | tee "$HASIL/telat.txt"
[ $TELAT -ge 0 ] || { echo "GAGAL: alarm bunyi sebelum waktunya"; exit 1; }
sleep 4
adb shell dumpsys audio | grep -iE "USAGE_ALARM" | tail -5 | tee "$HASIL/audio.txt" || true
adb exec-out screencap -p > "$HASIL/bunyi.png"
adb logcat -d -b crash | tee "$HASIL/crash.txt"
grep -q "isForeground=true" "$HASIL/layanan.txt" || { echo "GAGAL: alarm tidak bunyi"; adb logcat -d | grep -iE "$P|sobat" | tail -60; exit 1; }
adb shell dumpsys activity activities | grep -q "AlarmActivity" || { echo "GAGAL: layar alarm tidak muncul"; exit 1; }
adb logcat -d -s SobatAlarm | tee "$HASIL/suara.txt"
grep -q "bunyi $PANJANG detik" "$HASIL/suara.txt" || { echo "GAGAL: yang bunyi bukan azan $NAMA"; exit 1; }
echo "LULUS: azan $NAMA bunyi dan layarnya muncul"
