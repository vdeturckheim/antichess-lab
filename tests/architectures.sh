#!/usr/bin/env bash
# Warm the arena with one solve, then time each backend on identical FENs.
# The last two positions get a single, separately reported stress trial.
set -euo pipefail
engine=${1:-build/antichess}
rounds=${ROUNDS:-5}
budget=${BUDGET:-20000000}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
head -1 tests/ladder.fen > "$out/input"
for ((i=0;i<rounds;i++)); do head -5 tests/ladder.fen >> "$out/input"; done
tail -2 tests/ladder.fen >> "$out/input"
echo "backend,setting,position,trial,outcome,expanded,stored,verified,search_us,total_us,hits"
for config in ${CONFIGS:-dfpn/2 native/64 hybrid/64 wave/512 graph/512}; do
    mode=${config%/*}
    setting=${config#*/}
    "$engine" "$mode" prove "$budget" "$setting" < "$out/input" > "$out/results" 2> "$out/stats" ||
        { cat "$out/stats" >&2; exit 1; }
    # The native checker has already finished. Check the serialized JSON
    # again with a separate rules implementation outside the timed process.
    paste "$out/input" "$out/results" | while IFS=$'\t' read -r fen certificate; do
        if [[ "$certificate" != '{"outcome":"unknown"}' ]]; then
            echo "$certificate" > "$out/proof"
            .venv/bin/python tests/verify.py "$fen" "$out/proof" >/dev/null
        fi
    done
    cut -d '"' -f4 "$out/results" > "$out/outcomes"
    paste "$out/outcomes" "$out/stats" |
        awk -v mode="$mode" -v setting="$setting" -v rounds="$rounds" '
        BEGIN {OFS=","}
        NF!=7 || ($1=="unknown")!=($4=="verified=0") {exit 1}
        NR>1 {
            i=NR-2
            stress=i>=5*rounds
            pos=stress?i-5*rounds+6:i%5+1
            trial=stress?1:int(i/5)+1
            for(j=2;j<=7;j++)sub(/^[^=]*=/,"",$j)
            print mode,setting,pos,trial,$1,$2,$3,$4,$5,$6,$7
        }
        END {if(NR!=5*rounds+3)exit 1}'
done
