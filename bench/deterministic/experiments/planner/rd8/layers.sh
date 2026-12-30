#!/usr/bin/env bash
# Select complete sets of hard replies, probe with the resident CUDA worker,
# then replay and join at every historical parent. Fresh directory per run.
set -euo pipefail
umask 077
export LC_ALL=C
unset FRONTIER_TT
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
owner=$(realpath "$2")
audit=$(realpath "$3")
roots=$(realpath "$4")
seed=$(realpath "$5")
mkdir -- "$6"
cd "$6"
sort -u "$roots" >next
cp "$seed" book
touch prior tried
check(){
    if [[ -s $1 ]];then
        "$b/check" <"$1" >"$2"
        "$audit" <"$1" |cmp - "$2"
    else : >"$2";fi
}
check book signs
for ((i=1;i<=${DEPTH:-6};i++));do
    [[ ! -e STOP && -s next ]] || break
    d=$PWD/round.$i
    mkdir "$d"
    mv next "$d/roots"
    "$b/frontier" "$d/roots" >"$d/current"
    cat prior "$d/current" |sort -u >"$d/all"
    cut -f1 "$d/all" >"$d/parents"
    "$b/graft" book "$d/current" >"$d/prior"
    awk -F'\t' 'FILENAME==ARGV[1]||FILENAME==ARGV[2]{seen[$1]++;next}
        !seen[$1] && !fen[$2]++' tried "$d/prior" "$d/current" >"$d/tasks"
    split -l "${BATCH:-400}" -d -a 5 "$d/tasks" "$d/chunk"
    : >"$d/raw"
    : >"$d/expected"
    for f in "$d"/chunk?????;do
        [[ -s $f ]] || continue
        [[ ! -e STOP && $(date +%s) -lt ${UNTIL:-4102444800} ]] || exit 3
        dest=$f.cuda
        mkdir "$dest"
        cp "$f" "$dest/tasks"
        (cd "$owner"; PROOFS=$dest SCORES=$dest/scores ./request "${SLOTS:-1000000}" 0 "${POLICY:-counter128}" "$dest")
        cut -f1 "$f" |sort >"$dest/want"
        awk 'NF!=5 || $5!~/^(-1|0|1)$/{exit 1}{print $1}' "$dest/scores" |sort |cmp - "$dest/want"
        awk '$5!=0{print $1"\t"$5}' "$dest/scores" >>"$d/expected"
        shopt -s nullglob
        files=("$dest"/*.json)
        if (( ${#files[@]} ));then
            awk 'FNR==1{k=FILENAME;sub(/^.*\//,"",k);sub(/\.json$/,"",k);print k"\t"$0}' "${files[@]}" >>"$d/raw"
        fi
        shopt -u nullglob
    done
    check "$d/raw" "$d/raw.signs"
    cut -f1,2 "$d/raw.signs" |sort |cmp - <(sort "$d/expected")
    cat "$d/raw" book >"$d/sources"
    "$b/graft" "$d/sources" "$d/all" >"$d/grafted"
    "$b/combine" "$d/parents" "$d/grafted" >"$d/joined"
    awk -F'\t' '!used[$1]++' "$d/joined" "$d/grafted" book >"$d/book"
    check "$d/book" "$d/signs"
    cp "$d/book" book
    cp "$d/all" prior
    cut -f1 "$d/tasks" >>tried
    "$b/frontier" "$d/roots" book >"$d/plan"
    awk -v limit="${WIDTH:-48}" -v gaps="${GAPS:-5}" -v rest="$d/rest" \
        -f "$p/../groups.awk" tried "$d/plan" >next
    awk 'FILENAME==ARGV[1]{root[$1]++;next}$1 in root' "$roots" "$d/signs" >"$d/solved"
    echo "$i $(wc -l <"$d/tasks") $(wc -l <"$d/raw") $(wc -l <"$d/joined") $(wc -l <next) $(wc -l <"$d/solved")"
    touch "$d/COMPLETE"
    [[ $(wc -l <"$d/solved") != $(sort -u "$roots" |wc -l) ]] || break
done
touch COMPLETE
