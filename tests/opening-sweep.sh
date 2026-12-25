#!/usr/bin/env bash
# Run from project root on the GX10. Native verification is timed.
set -euo pipefail
export ANTI_PROFILE=1
engine=${1:-build/antichess}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
c++ -O3 -std=c++20 tests/replies.cpp -o "$out/replies"
"$out/replies" > "$out/all"
paste <(printf '%s\n' e2e4 d2d4 d2d3 b1c3e7e6 h2h4f7f5 b2b4h7h5) <(head -6 tests/ladder.fen) > "$out/ladder"
echo 'suite,backend,width,burst,limit,trial,moves,outcome,expanded,stored,verified,search_us,total_us,hits,batches,levels,tasks'
run() {
    local suite=$1 input=$2 limit=$3 mode=$4 width=$5 burst=$6 rounds=$7
    { head -1 tests/ladder.fen; for ((i=0;i<rounds;i++));do cut -f2 "$input";done; } > "$out/fens"
    taskset -c 5-9,15-19 "$engine" "$mode" prove "$limit" "$width" "$burst" <"$out/fens" >"$out/json" 2>"$out/log" ||
        { tail "$out/log" >&2; exit 1; }
    paste <(cut -d '"' -f4 "$out/json") "$out/log" |
    awk -v suite="$suite" -v mode="$mode" -v w="$width" -v b="$burst" -v cap="$limit" -v reps="$rounds" '
        BEGIN{OFS=","}
        NR==FNR{key[n++]=$1;next}
        NF!=10 || ($1=="unknown")!=($4=="verified=0"){exit 1}
        FNR>1{for(i=2;i<=10;i++)sub(/^[^=]*=/,"",$i);
        print suite,mode,w,b,cap,int((FNR-2)/n)+1,key[(FNR-2)%n],$1,$2,$3,$4,$5,$6,$7,$8,$9,$10}
        END{if(FNR!=1+n*reps)exit 1}' "$input" -
}
screen=("dfpn 1 0" "tickets 4096 0" "wave 4096 0" "tickets 256 0" "graph 4096 0" "burst 4096 4")
repeat=("tickets 256" "wave 4096" "dfpn 1" "tickets 4096" "graph 4096")
ladder=("dfpn 1" "tickets 4096" "wave 4096" "graph 4096")
if [[ ${2:-} == priority ]]; then
    screen=("dfpn 1 0" "negamax 4096 0" "tickets 4096 0" "adaptive 4096 0" "counter 4096 0" "offers 4096 0" "branches 128 0" "negamax 256 0" "tickets 256 0")
    repeat=("tickets 256" "negamax 256" "adaptive 4096" "tickets 4096" "negamax 4096" "dfpn 1" "counter 4096" "branches 128")
    ladder=("dfpn 1" "adaptive 4096" "tickets 4096" "negamax 4096" "counter 4096" "offers 4096" "branches 128")
fi
for spec in "${screen[@]}"; do
    read -r mode width burst <<< "$spec"
    run census "$out/all" 1000000 "$mode" "$width" "$burst" 1 |tee -a "$out/screen"
done
# Follow up on the union of successes rather than selecting one engine's wins.
awk -F, '$8!="unknown"{print $7}' "$out/screen" |sort -u > "$out/keys"
awk 'NR==FNR{ok[$1]=1;next} $1 in ok' "$out/keys" "$out/all" > "$out/subset"
for spec in "${repeat[@]}"; do
    read -r mode width <<< "$spec"
    run followup "$out/subset" 1000000 "$mode" "$width" 0 3
done
for spec in "${ladder[@]}"; do
    read -r mode width <<< "$spec"
    run ladder "$out/ladder" 20000000 "$mode" "$width" 0 3
done
