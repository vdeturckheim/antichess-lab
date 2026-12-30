#!/usr/bin/env bash
# Run on one completed rank from final/a3/siblings. Source must be offline.
set -euo pipefail
export LC_ALL=C
[[ $# == 6 && "$3" =~ ^[0-3]$ ]] || { echo 'usage: compile.sh WEEK_TOOLS BIN RANK DIRECT EXTRA NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
b=$(realpath "$2")
r=$3
direct=$(realpath "$4")
more=$(realpath "$5")
root=$(tail -1 "$direct/tasks")
[[ -s "$more/more.db" && ! -s "$more/more.db-wal" && ! -s "$more/more.db-journal" ]]
[[ $root == xc2c4b7b5c4b5d7d6???? && -s $more/4/save/report && $(cut -f1 "$more/4/save/report") == "$root" ]]
mkdir "$6"
cd "$6"
mkdir data
cp "$more/more.db" base.db
"$w/book" base.db check
graphs=("$direct/$root/attempt/graph" "$more"/{1,2,3,4}/save/graph)
for i in 0 1 2 3 4;do
    folder=$(dirname "${graphs[i]}")
    cat "$folder/report" >>data/search.tsv
    if ((i));then
        awk -v i="$i" 'FNR>1{print i"\t"$0}' "$more/$i/batch/rounds.tsv" >>data/gpu.tsv
        awk -v i="$i" '{print i"\t"$0}' "$more/$i/trace" >>data/retries.tsv
    fi
done
trial(){
    local stage=$1 db=$2 name
    shift 2
    name=$stage
    /usr/bin/time -f '%e %U %M %x' -o time "$b/merge" "$db" "$root" black "$name" "$@" >record
    # Each row has its own full history. Never accept a worker score.
    "$w/check" <"$name/solved" >"$name/signed"
    "$w/bits" <"$name/solved"|cmp - "$name/signed"
    awk '$2!=1{exit 1}' "$name/signed"
    awk -v r="$r" -v t="$stage" 'NR==1{print r"\t"t"\t"$0}' record |paste - time >>data/measurements.tsv
}
trial union base.db "${graphs[@]}"
cp base.db augmented.db
"$w/book" augmented.db add <union/solved
for i in 0 1 2 3 4;do
    trial before$i base.db "${graphs[i]}"
    trial after$i augmented.db "${graphs[i]}"
done
if ((r==3));then
    [[ $root == xc2c4b7b5c4b5d7d6d1c2 ]]
    sort after0/pending >data/pending
    sort after0/signed >data/signed
    "$b/trees" encode <after0/solved|zstd -q -c >data/proofs.zst
fi
cut -f1,2,7-10 data/measurements.tsv
