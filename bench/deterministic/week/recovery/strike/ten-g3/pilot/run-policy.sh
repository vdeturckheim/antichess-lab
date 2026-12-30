#!/usr/bin/env bash
# A policy can certify avoidance of defeat only. The win driver has its
# own verifiers and storage format. Keep unfinished proposals for resume.
set -euo pipefail
export LC_ALL=C
usage(){
    echo "usage: run-policy.sh ENGINE POLICY_BIN KEY NEW_OUTPUT PIECES [SLOTS [STATES [WEIGHT [PROFILE [SCALE]]]]]" >&2
    exit 1
}
(( $#>=5 && $#<=10 )) || usage
: "${WDL:?set WDL to local antichess tables}"
engine=$(realpath "$1")
saved=${POLICY_SEED:-}
[[ -z $saved || ( -f $saved && -r $saved ) ]] || usage
bin=$(realpath "$2")
k=$3
pieces=$5
slots=${6:-15000000}
cap=${7:-20000000}
weight=${8:-8}
profile=${9:-14}
scale=${10:-0}
side=${PILOT_SIDE-white}
sign=${PILOT_SIGN-1}
[[ $k =~ ^x[a-h1-8kqrn]+$ && $pieces == [3456] ]] || usage
[[ $cap =~ ^[1-9][0-9]{0,8}$ && $weight =~ ^(0|[1-9][0-9]{0,3})$ ]] || usage
opts=()
case "$side" in white) ;; black) opts=(black);; *) usage;; esac
prefix=${POLICY_PREFIX:-/dev/null}
[[ -r $prefix ]] || usage
mkdir "$4"
out=$(realpath "$4")
stage(){
    local name=$1
    shift
    /usr/bin/time -o "$out/$name.time" -f '%e\t%M' "$@"
}
start=$EPOCHREALTIME
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$k" "$side" "$sign" "$pieces" \
    "$slots" "$cap" "$weight" "$profile" "$scale" >"$out/request.tsv"
if [[ -n $saved ]];then
    # Reuse only move proposals. The generator checks their history prefix
    # and move legality. The verifiers have no access to these hints.
    stage seed cat "$saved" >"$out/seed" 2>"$out/seed.log" || exit 2
    touch "$out/seed.reused"
else
    stage seed "$engine/policy-seed" "$k" "$pieces" "$slots" "$profile" "$scale" \
        >"$out/seed" 2>"$out/seed.log" || exit 2
fi
stage propose "$bin/propose" "$k" "$out/seed" "$cap" "$weight" "$prefix" "${opts[@]}" \
    >"$out/partial" 2>"$out/propose.log" || exit 3
# Replay in separate processes. An error, a truncated stream or a stats
# mismatch leaves the candidate unverified.
jobs=()
for v in mail bits;do
    stage "$v" "$bin/$v" "$k" "${opts[@]}" <"$out/partial" >"$out/$v.stats" &
    jobs+=("$!")
done
ok=1
for j in "${jobs[@]}";do wait "$j" || ok=0;done
[[ $ok == 1 && -s $out/mail.stats ]] || exit 4
cmp "$out/mail.stats" "$out/bits.stats"
mkdir "$out/candidate"
mv "$out/partial" "$out/candidate/policy"
cp "$out/mail.stats" "$out/candidate/stats"
printf '%s\t%s\tNONLOSS\n' "$k" "$side" >"$out/candidate/result"
awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN{printf "%.6f\n", b-a}' >"$out/seconds"
mv "$out/candidate" "$out/verified"
cat "$out/verified/result" "$out/verified/stats"
