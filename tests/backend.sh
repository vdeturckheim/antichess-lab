#!/usr/bin/env bash
# Exercise win/loss polarity, a compulsory en passant, a promotion, and
# consecutive roots with different terminal states on the same arena.
set -euo pipefail
engine=$1
backend=$2
output=$("$engine" "$backend" prove 50000 <<'FENS'
8/8/8/8/8/8/p7/K7 w - - 0 1
p7/P7/8/8/8/8/8/8 w - - 0 1
8/8/8/3pP3/8/8/8/8 w - d6 0 1
1r6/P7/8/8/8/8/8/8 w - - 0 1
8/8/8/8/8/8/8/K7 b - - 0 1
FENS
)
[[ $(cut -d '"' -f4 <<< "$output") == $'loss\nwin\nloss\nloss\nwin' ]]
[[ $output == *'"move":"e5d6"'* && $output == *'"move":"a7b8k"'* ]]
limited=$(echo "8/8/8/8/8/8/p7/K7 w - - 0 1" | "$engine" "$backend" prove 1)
[[ "$limited" == '{"outcome":"unknown"}' ]]
if [[ $backend == graph ]]; then
    # Reuse the arena on a position with same-ply transpositions. Both
    # searches must rediscover shared edges and pass the native verifier.
    stats=$(mktemp)
    trap 'rm -f "$stats" "$stats.out"' EXIT
    fen=$(head -1 "$(dirname "$0")/ladder.fen")
    printf '%s\n' "$fen" "$fen" | "$engine" graph prove 2000000 512 \
        2>"$stats" | cut -d '"' -f4 > "$stats.out"
    [[ $(cat "$stats.out") == $'win\nwin' ]]
    [[ $(grep -c 'hits=[1-9]' "$stats") == 2 ]]
fi
if [[ $backend =~ ^(tickets|burst|negamax|bands|material|adaptive|offers|counter|branches)$ ]]; then
    # Non-power-of-two widths exercise uneven partitioning. The e4 proof
    # also exercises GPU certificate packing and reuse of the work arena.
    fen=$(head -1 "$(dirname "$0")/ladder.fen")
    width=513
    if [[ $backend == branches ]]; then width=97; fi
    outcomes=$(printf '%s\n' "$fen" "$fen" | "$engine" "$backend" prove 5000000 "$width" 4 | cut -d '"' -f4)
    [[ $outcomes == $'win\nwin' ]]
fi
