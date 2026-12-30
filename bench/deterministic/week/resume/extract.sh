#!/usr/bin/env bash
# Read sealed slices only. Output consists of private aggregate measurements
# and unresolved estimates. No proof or position is sent to a worker.
set -euo pipefail
export LC_ALL=C
umask 077
p=$(cd "$(dirname "$0")" && pwd)
root=$(realpath "$1")
first=$2
last=$3
[[ $first =~ ^[1-9][0-9]*$ && $last =~ ^[1-9][0-9]*$ && $first -le $last ]]
mkdir -- "$4"
cd "$4"
files=()
: >preload
for ((i=first;i<=last;i++));do
    dir=$root/gpu/$(printf '%07d' "$i")
    [[ -e $dir/SEALED ]]
    (cd "$dir";sha256sum -c --quiet SHA256SUMS;sha256sum -c --quiet summary.sha256)
    mkdir "$i"
    cp "$dir"/{settings,rounds.tsv} "$i"/
    cap=$(awk '{sub(/^.*,/, "",$4);print $4}' "$i/settings")
    [[ $cap =~ ^[1-9][0-9]*$ ]]
    # The outer archive contains nested .tar.zst frames in filesystem
    # order. Report inter-slice overlap separately from within-slice hits.
    tar -I zstd -xOf "$dir/chunks.tar.zst"|zstd -qdc|tar -ixOf - tasks.tsv gpu/scores.tsv |
        awk -F'\t' -v cap="$cap" 'BEGIN{OFS="\t"}
        NF==11{
            if(!($1 in fen)||$6>cap||$5!~/^(-1|0|1)$/)exit 1
            print $1,fen[$1],$2,$3,$4,$5,$6,$8
            if(!$5&&!$11&&$2>0&&$3>0)print fen[$1],$2,$3,$4,$6,cap >>"preload"
            delete fen[$1];next
        }
        NF==4||NF==5{
            if(split($2,a," ")!=6||($1 in fen))exit 1
            fen[$1]=a[1]" "a[2]" "a[4];next
        }
        {exit 1}
        END{if(length(fen)!=0)exit 1}' >"$i/rows"
    test "$(awk 'NR>1{n+=$4}END{print n+0}' "$i/rounds.tsv")" == "$(wc -l <"$i/rows")"
    files+=("$i/rows")
done
# The in-memory overlap audit is intended for a short window, not the
# entire campaign. Long runs can seed successive smaller windows.
awk -f "$p/overlap.awk" "${files[@]}" >analysis.csv
