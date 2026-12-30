#!/usr/bin/env bash
# Positive replay and targeted corruption checks.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
[[ $# == 3 ]]
w=$(realpath "$1");white=$(realpath "$2")
bash "$d/replay.sh" "$w" "$white" "$3" |cmp - "$d/results"
cd "$3"
reject(){
    if "$@" >bad.out 2>bad.err;then echo "accepted broken input" >&2;exit 1;fi
}
sed -n '1p' safety.keys >one
k=$(cat one)
head -c -1 "$d/safety/policy" >truncated
{ printf '\377';tail -c +2 "$d/safety/policy"; } >illegal
for v in bits mail;do
    reject "./$v" "$k" <truncated
    reject "./$v" "$k" <illegal
done
# Replace the first graph with a stream for another position.
mkdir wrong
ln f7.dag wrong/1.dag
head -1 manifest >first
for v in verify verifybits;do reject "$white/$v" wrong <first;done
echo 'PASS both queen defenses and six corruption controls'
