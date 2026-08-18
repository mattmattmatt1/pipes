#!/bin/bash
# Pull the on-device playtest log from a debug/sideload install.
set -e
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
OUT="${1:-store/playtest/device.jsonl}"
mkdir -p "$(dirname "$OUT")"
adb exec-out run-as com.montesec.pipes cat files/playtest.jsonl > "$OUT"
echo "wrote $OUT ($(wc -l < "$OUT") events)"
