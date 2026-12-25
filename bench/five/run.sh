#!/usr/bin/env bash
# Produce a verified census and a checksum per table. Output files are independent checkpoints.
set -euo pipefail
d=${FIVE_DIR:-build/five}
mkdir -p "$d"
bin=${FIVE_BIN:-$d/solve}
for c in "$@";do
 [[ "$c" =~ ^[NBRQK]+v[NBRQK]+$ ]] || exit 2
 [[ -s "$d/$c.csv" ]] && continue
 "$bin" "$c" "$d/$c.i16" >"$d/$c.tmp" 2>"$d/$c.log"
 (cd "$d";sha256sum "$c.i16" >"$c.sha256")
 [[ "$(wc -l <"$d/$c.tmp")" -eq 2 ]]
 mv "$d/$c.tmp" "$d/$c.csv"
 cat "$d/$c.csv"
 if [[ "${KEEP_RANKS:-0}" != 1 ]];then rm "$d/$c.i16";fi
done
