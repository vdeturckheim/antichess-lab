#!/usr/bin/env bash
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(cat "$here/../dxe6last/anchor")
cmp "$here/anchor" "$here/../bxa6/open"
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
mkdir graphs
n=$(wc -l <"$here/manifest")
for ((i=1;i<=n;i++));do zstd -dc "$here/$i.zst" >graphs/$i.dag;done
zstd -dc "$here/wins.zst" >trees
for a in a7a6 a7a5;do
    k=$p${a}b5a6a8a6f1a6g8f6
    [[ $(kids "${k}a6c8") == "${k}a6c8d7c8" ]]
    target=${k}a6c8d7c8g1h3
    kids "$target" >"$a.legal"
    sed "s/^\(${p}\)a7a6/\1$a/" trees >"$a.trees"
    sed "s/^\(${p}\)a7a6/\1$a/" "$here/manifest" >"$a.manifest"
    for v in check bits;do
        "$bin/$v" <"$a.trees" >"$a.$v"
        sed "s/^\(${p}\)a7a6/\1$a/" "$here/sign.tsv" |cmp - "$a.$v"
    done
    for v in verify verifybits;do
        "$w/$v" graphs <"$a.manifest" >"$a.$v"
        sed "s/^\(${p}\)a7a6/\1$a/" "$here/graph.tsv" |cmp - "$a.$v"
    done
    cp "$a.legal" "$a.starts"
    for suffix in f6g8h4h5 f6g4f3g4 f6e4f3e4 f6e8h3g5;do
      kids "$target$suffix" >>"$a.starts"
    done
    # Each positive row must be a direct, full-history win. Here all
    # selected Black moves yield White-to-move positions.
    cat "$a.check" "$a.verify" >"$a.wins"
    awk 'NR==FNR{if ($1 in w) exit 1; w[$1]=$2;next}
        !($1 in w){print $1;next}
        w[$1]!=1{exit 1}' "$a.wins" "$a.starts" >"$a.open"
    for suffix in '' f6g8h4h5 f6g4f3g4 f6e4f3e4 f6e8h3g5;do
        key=$target$suffix
        kids "$key"|awk -v k="$key" 'NR==FNR{won[$1]=$2;next}
          {n+=won[$1]==1;t++} END{print k "\t" n+0 "\t" t}' "$a.wins" - >>"$a.counts"
    done
    sed "s/^\(${p}\)a7a6/\1$a/" "$here/open" |cmp - "$a.open"
    sed "s/^\(${p}\)a7a6/\1$a/" "$here/counts" |cmp - "$a.counts"
    cat "$a.counts"
done
# These two optional continuations reach the same position. Neither is
# treated as a solved leaf. Replay from each history remains mandatory.
target=$(cat "$here/anchor")a6c8d7c8g1h3
printf '%s\n' "${target}f6e4f3e4e6e5h1h2f7f5e4f5e7e6" \
              "${target}f6g4f3g4e6e5h1h2f7f5g4f5e7e6" >overlap
"$bin/check" --positions <overlap |cut -f2- >positions
[[ $(wc -l <positions) == 2 ]]
[[ $(sort -u positions|wc -l) == 1 ]]
