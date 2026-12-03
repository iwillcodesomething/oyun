#!/usr/bin/env bash
# B1 · Ağ testi: 1 host + 2 istemci, aynı makinede üç başsız Godot süreci (127.0.0.1).
# Geçme koşulu: hiç "KONTROL ... KALDI" yok, hiç SCRIPT ERROR yok, en az 16 GEÇTİ.
set -uo pipefail
G="${GODOT_PATH:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/game"
OUT="${1:-/tmp/net-test}"
mkdir -p "$OUT"
timeout 120 "$G" --headless --path "$DIR" --import < /dev/null > /dev/null 2>&1
timeout 60 "$G" --headless --path "$DIR" --script res://tests/net_iki.gd -- --rol host > "$OUT/host.log" 2>&1 < /dev/null &
sleep 3
timeout 50 "$G" --headless --path "$DIR" --script res://tests/net_iki.gd -- --rol istemci --ad A > "$OUT/a.log" 2>&1 < /dev/null &
sleep 1
timeout 50 "$G" --headless --path "$DIR" --script res://tests/net_iki.gd -- --rol istemci --ad B > "$OUT/b.log" 2>&1 < /dev/null &
wait
grep -h "KONTROL\|^NET" "$OUT"/host.log "$OUT"/a.log "$OUT"/b.log
echo "---"
grep -nE "SCRIPT ERROR|^ERROR: .*(RPC|rpc|Node not found|checksum)" "$OUT"/*.log && { echo "HATA SATIRI VAR"; exit 1; }
GECTI=$(cat "$OUT"/*.log | grep -c "KONTROL .* GEÇTİ")
KALDI=$(cat "$OUT"/*.log | grep -c "KONTROL .* KALDI")
echo "Ağ testi: $GECTI geçti, $KALDI kaldı"
[ "$KALDI" -eq 0 ] && [ "$GECTI" -ge 16 ]
