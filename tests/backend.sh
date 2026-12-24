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
