#!/usr/bin/env bash
# Combine checked continuations with the seven-board frontier. No search.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
usage(){
    echo "usage: assemble.sh BIN NEW_DIR [--json TSV] [--dag MANIFEST DIR] [--proof KEY STREAM] ..." >&2
    exit 2
}
(($#>=2))||usage
bin=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
shift 2
root=xc2c4b8c6d1b3
"$p/replay.sh" "$bin"
gzip -dc "$p/support.tsv.gz" >"$out/trees"
decode(){
    case "$1" in
        *.gz) gzip -dc -- "$1";;
        *.zst) zstd -qdc -- "$1";;
        *) cat -- "$1";;
    esac
}
dagcheck(){
    "$bin/verify-dag" "$2" <"$1" >"$3"
    "$bin/verify-dag-bits" "$2" <"$1" |cmp - "$3"
}
args=()
i=0
while (($#));do
    i=$((i+1))
    entry=$out/input.$i
    mkdir "$entry"
    case $1 in
        --json)
            (($#>=2))||usage
            decode "$2" |awk 1 >"$entry/trees"
            "$bin/check" <"$entry/trees" >"$entry/signs"
            "$bin/bits" <"$entry/trees" |cmp - "$entry/signs"
            cat "$entry/trees" >>"$out/trees"
            shift 2
            ;;
        --dag|--proof)
            (($#>=3))||usage
            if [[ $1 == --proof ]];then
                printf '%s\t1\n' "$2" >"$entry/manifest"
                decode "$3" >"$entry/1.dag"
                dir=$entry
            else
                cp -- "$2" "$entry/manifest"
                dir=$(realpath "$3")
            fi
            dagcheck "$entry/manifest" "$dir" "$entry/signs"
            args+=("$entry/manifest" "$dir")
            shift 3
            ;;
        *) usage;;
    esac
done
JOIN_SELECT=1 "$bin/join" "$root" "$p/open.keys" "$out/trees" "$out/dag" "${args[@]}" >"$out/gaps.tsv"
if [[ -f $out/dag/1.dag ]];then
    [[ ! -s $out/gaps.tsv ]]
    printf '%s\t1\n' "$root" >"$out/manifest"
    dagcheck "$out/manifest" "$out/dag" "$out/pending"
    awk -v root="$root" 'NF!=6||$1!=root||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$out/pending"
    mv "$out/pending" "$out/VERIFIED"
    echo "Black win after 1.c4 Nc6 2.Qb3 independently verified"
    cat "$out/VERIFIED"
else
    [[ -s $out/gaps.tsv ]]
    if ((i==0));then cut -f1 "$out/gaps.tsv"|sort|cmp - "$p/leaders";fi
    "$bin/join" --safe <"$out/gaps.tsv" |sort -u >"$out/next.keys"
    echo "2.Qb3 unresolved. Remaining DAG gaps $(wc -l <"$out/gaps.tsv")."
fi
