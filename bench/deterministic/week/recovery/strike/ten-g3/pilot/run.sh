#!/usr/bin/env bash
# Complete a DFPN plan or try the suffix of an existing proof. The
# verified directory appears only after both replays agree.
set -euo pipefail
export LC_ALL=C
usage() {
    echo "usage: run.sh BIN KEY NEW_DIRECTORY PIECES [SLOTS [STEPS [PROFILE [SCALE]]]]" >&2
    echo "       run.sh BIN KEY NEW_DIRECTORY --reuse SOURCE.dag FIRST_MOVE" >&2
    exit 1
}
[[ $# -ge 4 && $# -le 8 ]] || usage
bin=$(realpath "$1")
side=${PILOT_SIDE-white}
[[ $side == white || $side == black ]] || usage
sign=${PILOT_SIGN-1}
[[ $sign == 1 || $sign == -1 ]] || usage
key=$2
[[ $key =~ ^x[a-h1-8kqrn]+$ ]] || usage
if [[ $4 == --reuse ]]; then
    [[ $# == 6 && $6 =~ ^[a-h][1-8][a-h][1-8][qrbnk]?$ && -s $5 ]] || usage
else
    : "${WDL:?Set WDL to the local antichess table directories}"
    pieces=$4
    slots=${5:-7000000}
    steps=${6:-5100000}
    profile=${7:-13}
    scale=${8:-6}
    [[ $pieces == [3456] ]] || usage
fi
mkdir -- "$3"
out=$(realpath "$3")
time_stage() {
    local stage=$1
    shift
    /usr/bin/time -f '%e\t%M' -o "$out/$stage.time" "$@"
}
start=$EPOCHREALTIME
if [[ $4 == --reuse ]]; then
    # Keep the stream beyond White's first decision. Even a perfect
    # suffix match is only a proposal under a different history.
    mkdir "$out/candidate"
    { printf '%s\n' "$6"; tail -n +2 -- "$5"; } >"$out/candidate/1.dag"
else
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$key" "$pieces" "$slots" "$steps" "$profile" "$scale" >"$out/request.tsv"
    time_stage pilot "$bin/pilot" "$key" "$pieces" "$slots" "$profile" "$scale" \
        >"$out/plan" 2>"$out/pilot.log" || { cat "$out/pilot.log" >&2; exit 2; }
    time_stage finish "$bin/finish" "$key" "$out/plan" "$steps" "$out/candidate" \
        >"$out/finish.tsv" 2>"$out/finish.log" || { cat "$out/finish.log" >&2; exit 3; }
fi
# The input flag records stream presence. Only replay determines the sign.
printf '%s\t1\n' "$key" >"$out/candidate/manifest"
for name in verify verifybits; do
    time_stage "$name" "$bin/$side/$name" "$out/candidate" \
        <"$out/candidate/manifest" >"$out/$name.tsv"
done
cmp "$out/verify.tsv" "$out/verifybits.tsv"
# Both verifiers check the winner relative to the original side to move.
awk -F '\t' -v k="$key" -v target="$sign" 'NF != 6 || $1 != k || $2 != target {bad=1} END{exit (bad || NR != 1)}' \
    "$out/verify.tsv"
cp "$out/verify.tsv" "$out/candidate/sign"
mv "$out/candidate" "$out/verified"
awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN{printf "%.6f\n", b-a}' >"$out/seconds"
cat "$out/verified/sign"
