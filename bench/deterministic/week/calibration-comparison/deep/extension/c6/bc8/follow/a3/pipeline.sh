#!/usr/bin/env bash
# Start both independent checkers while the proposal file grows. The
# process producing it must finish successfully. No partial sign escapes.
set -euo pipefail
if [[ $# != 5 ]];then
    echo 'usage: pipeline.sh BULK_BIN CHECKERS KEY SEED NEW_DIR' >&2
    exit 2
fi
bulk=$(realpath "$1")
checks=$(realpath "$2")
key=$3
seed=$(realpath "$4")
if [[ -n ${BULK_PREFIX:-} ]];then export BULK_PREFIX=$(realpath "$BULK_PREFIX");fi
mkdir "$5";cd "$5"
: >candidate
"$bulk/propose" "$key" "$seed" >candidate 2>proposal.log &
producer=$!
consume(){
    tail --pid="$producer" --sleep-interval=0.2 -c+1 -f candidate |
        "$checks/$1" "$key" >"$1.stats"
}
consume bits &
bits=$!
consume mail &
mail=$!
status=0
for p in "$producer" "$bits" "$mail";do
    if ! wait "$p";then status=1;fi
done
if ((status));then
    echo "candidate remains provisional" >&2
    exit 1
fi
cmp bits.stats mail.stats
awk -v n="$(wc -c <candidate)" '
    $1=="states"&&$2>0&&$3=="choices"&&$4==n&&$5=="black_moves"&&$7=="terminals"{ok++}
    END{if(NR!=1||ok!=1)exit 1}' mail.stats
mv candidate verified.moves
cat mail.stats
