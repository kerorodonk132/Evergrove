#!/usr/bin/env bash
# soak_monitor.sh <apk> <minutes> <outdir>
# Installs the soak build on the running emulator, starts it and watches it
# for <minutes>: if the game closes, it records why (Android's crash log, exit
# reasons, the log just before) and starts it again. Memory is sampled every
# minute. Everything goes into <outdir>, with a short summary.txt.
set -u
APK="$1"; MINUTES="$2"; OUT="$3"
PKG=com.kerorodonk132.thistlewake
mkdir -p "$OUT"
adb wait-for-device
# Keep the screen on: a sleeping screen pauses the game.
adb shell svc power stayon true
adb shell settings put system screen_off_timeout 2147483647
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard 2>/dev/null || true
adb install -r "$APK" || { echo "SOAKMON install failed" | tee "$OUT/summary.txt"; exit 1; }
adb logcat -c
adb logcat -v time > "$OUT/logcat.txt" 2>&1 &
LOGPID=$!
start_game() { adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; }
START=$(date +%s)
END=$(( START + MINUTES * 60 ))
CLOSES=0
LAUNCHES=1
echo "minute,pss_kb" > "$OUT/memory.csv"
start_game
sleep 25
LAST_MEM=0
LAST_INFO=0
while [ "$(date +%s)" -lt "$END" ]; do
  PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r')
  if [ -z "$PID" ]; then
    CLOSES=$((CLOSES + 1))
    MIN=$(( ( $(date +%s) - START ) / 60 ))
    echo "SOAKMON minute $MIN: the game closed (#$CLOSES)" | tee -a "$OUT/events.txt"
    adb logcat -b crash -d > "$OUT/crash_$CLOSES.txt" 2>&1
    adb shell dumpsys activity exit-info "$PKG" 2>/dev/null | head -80 > "$OUT/exit_$CLOSES.txt"
    tail -n 300 "$OUT/logcat.txt" > "$OUT/before_close_$CLOSES.txt"
    start_game
    LAUNCHES=$((LAUNCHES + 1))
    sleep 25
    continue
  fi
  NOW=$(date +%s)
  if [ $(( NOW - LAST_MEM )) -ge 60 ]; then
    LAST_MEM=$NOW
    PSS=$(adb shell dumpsys meminfo "$PKG" 2>/dev/null | tr -d '\r' | grep -m1 "TOTAL PSS:" | awk '{print $3}')
    echo "$(( (NOW - START) / 60 )),${PSS:-}" >> "$OUT/memory.csv"
  fi
  # Android's full memory breakdown every 10 minutes (heap, graphics, ...).
  if [ $(( NOW - LAST_INFO )) -ge 600 ]; then
    LAST_INFO=$NOW
    adb shell dumpsys meminfo "$PKG" 2>/dev/null | tr -d '\r' > "$OUT/meminfo_$(( (NOW - START) / 60 )).txt"
  fi
  sleep 15
done
adb shell am force-stop "$PKG"
sleep 2
kill "$LOGPID" 2>/dev/null
# The summary.
{
  echo "Played $MINUTES minutes, launches $LAUNCHES, closed by itself $CLOSES time(s)."
  echo "ANRs (not responding): $(grep -c "ANR in $PKG" "$OUT/logcat.txt")"
  echo "Laps: $(grep -c 'SOAK lap' "$OUT/logcat.txt"), soak finished: $(grep -c 'SOAK DONE' "$OUT/logcat.txt")"
  echo "Script errors in the log: $(grep -c 'SCRIPT ERROR' "$OUT/logcat.txt"), errors the game logged: $(grep -c 'SOAK error' "$OUT/logcat.txt")"
  FIRST=$(awk -F, 'NR==2 {print $2}' "$OUT/memory.csv")
  LAST=$(tail -n 1 "$OUT/memory.csv" | cut -d, -f2)
  MAX=$(awk -F, 'NR>1 && $2+0 > m {m=$2+0} END {print m}' "$OUT/memory.csv")
  echo "Memory (PSS, KB): first ${FIRST:-?}, last ${LAST:-?}, highest ${MAX:-?}"
  echo
  echo "Game errors:"
  grep 'SOAK error' "$OUT/logcat.txt" | sed 's/^.*SOAK error: //' | sort | uniq | head -40
  echo
  echo "Closes:"
  cat "$OUT/events.txt" 2>/dev/null
  echo
  echo "Last status lines:"
  grep 'SOAK status' "$OUT/logcat.txt" | tail -n 5 | sed 's/^.*SOAK status/SOAK status/'
} > "$OUT/summary.txt"
cat "$OUT/summary.txt"
# Keep the full log small: only the game's own lines and Android's crash lines.
grep -E "godot|AndroidRuntime|DEBUG|libc|ActivityManager|ANR|lowmemorykiller|SOAK" "$OUT/logcat.txt" | gzip > "$OUT/logcat_game.txt.gz"
rm -f "$OUT/logcat.txt"
exit 0
