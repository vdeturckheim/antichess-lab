#!/usr/bin/env bash
# Snapshot completed Black rounds without modifying active checkpoints.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
umask 077
[[ $# -ge 4 ]] || { echo 'usage: snapshot.sh BIN BLACK_CHECKERS LANE NEW_DIR [MORE_TREES...]' >&2;exit 2; }
w=$(realpath "$1")
b=$(realpath "$2")
lane=$(realpath "$3")
mkdir "$4";target=$(realpath "$4")
shift 4
touch "$target/extra"
for f in "$@";do cat "$f" >>"$target/extra";done
cd "$target"
while read -r move;do
    key=xc2c4b8c6$move
    dir=$lane/$key
    [[ -s $dir/timeline ]] || continue
    mkdir "$key";cd "$key"
    awk '$4=="black"{print $2}' "$dir/timeline" >rounds
    : >paths
    while read -r i;do
        files=("$dir"/round."$i".*/{cpu,after,full,reused,rebuilt}/graph.zst)
        for path in "${files[@]}";do
            [[ -s $path ]] || continue
            zstd -qdc "$path" |cut -f1 >>paths
        done
    done <rounds
    [[ -s paths ]] || { cd ..;continue; }
    sort -u paths >graph
    "$w/book" "$lane/checked.db" probe <graph >donors
    awk -v k="$key" 'index($1,k)==1&&(!($1 in seen)||length($0)<length(seen[$1])){seen[$1]=$0}
        END{for(i in seen)print seen[i]}' donors ../extra |sort >hits
    if [[ -s hits ]];then
        "$w/check" <hits >hits.sign
        "$w/bits" <hits |cmp - hits.sign
    fi
    for mode in plain shortest exclude;do
        flags=()
        if [[ $mode != plain ]];then flags+=(JOIN_SELECT=1);fi
        if [[ $mode == exclude ]];then flags+=(JOIN_COUNTER=1);fi
        env "${flags[@]}" "$w/join" "$key" graph hits "$mode" >"$mode.open"
        if [[ -f $mode/1.dag ]];then
            printf '%s\t1\n' "$key" >"$mode/manifest"
            for v in verify verifybits;do
                "$b/$v" "$mode" <"$mode/manifest" >"$mode/$v.tsv"
            done
            cmp "$mode/verify.tsv" "$mode/verifybits.tsv"
            awk 'NR!=1||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$mode/verify.tsv"
            touch "$mode/VERIFIED"
        fi
    done
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$key" "$(wc -l <graph)" "$(wc -l <hits)" \
        "$(wc -l <plain.open)" "$(wc -l <shortest.open)" "$(wc -l <exclude.open)" >>../results
    cd ..
done <"$lane/tracks"
cat results
touch COMPLETE
