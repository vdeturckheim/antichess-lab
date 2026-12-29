#!/usr/bin/env bash
# Workers share no mutable state. A fixed order and node allocation per key
# make scheduling irrelevant to the winning certificate.
set -euo pipefail
export LC_ALL=C
if [[ ${1:-} == --one ]]; then
    i=$2
    IFS=$'\t' read -r key fen hint <"work/$i.task"
    colors="white black"
    [[ $fen == *" w "* ]] || colors="black white"
    profiles=("6 0 96 $hint" "12 4 80 -" "4 16 144 -")
    if [[ $hint != - && $passes -gt 1 ]]; then
        # A suggestion must never crowd out the first native pass.
        profiles=("6 0 96 $hint" "6 0 96 -" "${profiles[@]:1}")
    fi
    attempt=0
    for profile in "${profiles[@]:0:passes}"; do
        read -r scale slack depth order <<<"$profile"
        for color in $colors; do
            attempt=$((attempt+1))
            f=work/$i
            printf '%s,%s,%s,%s,%s,%s,' "$key" "$color" "$scale" "$slack" "$depth" "$order" >>"$f.stats"
            env -u REPACK BLACK_DEPTH="$depth" TARGET_COLOR="$color" ORDER_MOVE="$order" \
                "$bin/compact" "$slots" 18 "$scale" "$slack" "$f.json" <<<"$fen" >>"$f.stats" 2>>"$f.log"
            if [[ -s $f.json ]]; then
                { printf '%s\t' "$key"; cat "$f.json"; } >"$f.try"
                rm "$f.json"
                if "$bin/check" <"$f.try" >"$f.sign" 2>>"$f.log"; then
                    mv "$f.try" "$f.proof"
                    exit 0
                fi
                echo rejected >>"$f.log"
                rm "$f.try"
            fi
            # Optional two-profile screen. Defer balanced trees after the
            # first pass and the opposite-color fourth pass on skewed trees.
            if [[ ${SCREEN_RATIO:-0} != 0 && $hint == - && $passes == 2 ]]; then
                if ((attempt==3)) || { ((attempt==1)) && awk -F, -v r="$SCREEN_RATIO" '
                    END{exit !(NF==17 && $7=="unknown" && $15>0 && $16>0 &&
                         $15<=r*$16 && $16<=r*$15)}' "$f.stats"; }; then
                    printf '%s\n' "$key" >"$f.deferred"
                    break 2
                fi
            fi
        done
    done
    printf '%s\tunknown\t0\n' "$key" >"work/$i.sign"
    exit 0
fi
[[ $# -ge 3 && $# -le 5 ]] || { echo "usage: solve.sh bin keys.txt NEW_DIR [slots [workers]]" >&2; exit 2; }
self=$(realpath "$0")
bin=$(realpath "$1")
out=$3
slots=${4:-2000000}
workers=${5:-2}
passes=${PASSES:-4}
[[ ${SCREEN_RATIO:-0} =~ ^(0|[1-9][0-9]{0,5})$ ]]
[[ $slots =~ ^[1-9][0-9]{0,9}$ && $workers =~ ^[1-9][0-9]{0,2}$ && $passes =~ ^[1-4]$ ]]
(( slots <= 4200000000 ))
[[ -z ${HINTS:-} || -z ${FISH:-} ]]
mkdir -- "$out"
mkdir "$out/work"
"$bin/check" --positions <"$2" >"$out/tasks.tsv"
: >"$out/reused.tsv"
if [[ -n ${BOOK:-} ]]; then
    # graft validates every source independently, including alternative proofs of one key.
    "$bin/graft" "$BOOK" "$out/tasks.tsv" >"$out/reused.tsv"
    if [[ -s $out/reused.tsv ]]; then "$bin/check" <"$out/reused.tsv" >"$out/hits.tsv"; fi
fi
if [[ -n ${HINTS:-} ]]; then
    cp -- "$HINTS" "$out/hints.tsv"
elif [[ -n ${FISH:-} ]]; then
    awk -F'\t' 'FILENAME==ARGV[1]{hit[$1]=1;next}
        !($1 in hit)' "$out/reused.tsv" "$out/tasks.tsv" >"$out/pending.tsv"
    : >"$out/moves.tsv"
    if [[ -s $out/pending.tsv ]]; then
        "$bin/guide" "$FISH" "${NODES:-10000}" <"$out/pending.tsv" >"$out/moves.tsv"
        cut -f1,2 "$out/moves.tsv" | cmp - "$out/pending.tsv"
    fi
    awk -F'\t' 'FILENAME==ARGV[1]{move[$1]=$3;next}
        {print $0"\t"($1 in move?move[$1]:"-")}' "$out/moves.tsv" "$out/tasks.tsv" >"$out/hints.tsv"
else
    awk '{print $0"\t-"}' "$out/tasks.tsv" >"$out/hints.tsv"
fi
awk -F'\t' 'NF!=3 || ($3!="-" && $3!~/^[a-h][1-8][a-h][1-8][nbrqk]?$/){exit 1}' "$out/hints.tsv"
cut -f1,2 "$out/hints.tsv" | cmp - "$out/tasks.tsv"
cd "$out"
touch hits.tsv
awk -F'\t' 'FILENAME==ARGV[1]{i[$1]=FNR;next}
  !($1 in i){exit 1}
  {f="work/"i[$1](FILENAME==ARGV[2]?".proof":".sign"); print >f;close(f)}' hints.tsv reused.tsv hits.tsv
awk -F'\t' 'FILENAME==ARGV[1]{hit[$1]=1;next}
  !($1 in hit){f="work/"FNR".task";print >f;close(f);print FNR}' hits.tsv hints.tsv >queue
export bin slots passes
xargs -r -n1 -P "$workers" bash "$self" --one <queue
: >proofs.tsv
: >status.tsv
: >deferred.txt
echo key,target,scale,slack,depth,order,result,nodes,expanded,used,generated,hits,search_s,local_s,pn,dn,excluded >attempts.csv
count=$(wc -l <tasks.tsv)
for ((i=1;i<=count;++i)); do
    cat "work/$i.sign" >>status.tsv
    if [[ -s work/$i.proof ]]; then cat "work/$i.proof" >>proofs.tsv; fi
    if [[ -s work/$i.deferred ]]; then cat "work/$i.deferred" >>deferred.txt; fi
    if [[ -s work/$i.stats ]]; then cat "work/$i.stats" >>attempts.csv; fi
done
cut -f1 tasks.tsv | cmp - <(cut -f1 status.tsv)
: >verified.tsv
if [[ -s proofs.tsv ]]; then
    "$bin/check" <proofs.tsv >verified.tsv
    awk '$2!="unknown"' status.tsv | cmp - verified.tsv
fi
touch COMPLETE
