#!/usr/bin/env bash
# One or both a-pawn histories. Always replay both knight histories.
set -euo pipefail
[[ $# == 3 || $# == 4 ]]||{ echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN NEW_DIR [a7a5|a7a6]' >&2;exit 2; }
white=$(realpath "$1")
bin=$(realpath "$2")
here=$(cd "$(dirname "$0")"&&pwd)
mkdir "$3";cd "$3"
p=$(cat "$here/../../../dxe6last/anchor")
base=$(cat "$here/anchor")
[[ $base == "$(cat "$here/../../anchor")a6c8d7c8g1h3f6e4f3e4e6e5h1h2f7f5e4f5e7e6" ]]
mkdir proof
for i in {1..8};do zstd -dc "$here/$i.zst" >proof/$i.dag;done
zstd -dc "$here/compact.zst" >compact
pawns=(a7a6 a7a5)
if [[ $# == 4 ]];then [[ $4 == a7a5 || $4 == a7a6 ]];pawns=("$4");fi
for pawn in "${pawns[@]}";do
    for f in e4 g4;do
        tag=$pawn.$f
        prefix=$p${pawn}b5a6a8a6f1a6g8f6a6c8d7c8g1h3f6${f}f3${f}e6e5h1h2f7f5${f}f5e7e6
        replace(){ sed "s/^$base/$prefix/" "$1"; }
        replace "$here/manifest" >"$tag.manifest"
        for v in verify verifybits;do
            "$white/$v" proof <"$tag.manifest" >"$tag.$v"
            replace "$here/graph.tsv" |cmp - "$tag.$v"
        done
        replace compact >"$tag.trees"
        for v in check bits;do
            "$bin/$v" <"$tag.trees" >"$tag.$v"
            replace "$here/compact.tsv" |cmp - "$tag.$v"
        done
        cat "$tag.check" "$tag.verify" >"$tag.wins"
        awk '$2!=1||n[$1]++{exit 1}END{if(NR!=32)exit 1}' "$tag.wins"
        for suffix in f5e6 f5e6f8a3c1a3 f5e6f8a3c1a3h8f8a3f8;do
            echo "$prefix$suffix" |"$bin/check" --positions|"$bin/expand"|cut -f1 >"$tag.legal"
            awk 'NR==FNR{w[$1]=1;next} !w[$1]' "$tag.wins" "$tag.legal" >"$tag.gaps"
            [[ $(wc -l <"$tag.gaps") -le 2 ]]
            echo "$tag $suffix $(($(wc -l <"$tag.legal")-$(wc -l <"$tag.gaps")))/$(wc -l <"$tag.legal")"
        done
        replace "$here/open"|cmp - "$tag.gaps"
    done
done
