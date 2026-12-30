#!/usr/bin/env bash
# Run from a private output directory. Reconstruct legal White replies
# independently for every order of the three Black sacrifices.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../.." && pwd)
qa=$week/alternatives/qa4
root=xc2c4b8c6d1a4
p=${root}b7b5a4b5c6b4b5d7c8d7g2g4d7g4
n=${p}b1c3
sed -n '1p;3,5p' "$qa/open.txt" >common
printf '%s\n' "${p}a2a4" "${p}b1a3" >>common
: >permutations
: >transport
: >side
for order in BQN BNQ QBN QNB NBQ NQB;do
    cp common "$order.open"
    for cap in f1e2 g1e2;do
        suffix=$(echo "$order" |sed "s/B/g4e2$cap/g;s/Q/d8d2e1d2/g;s/N/b4a2c3a2/g")
        if [[ $cap == f1e2 ]];then
            start=${n}g4e2f1e2b4a2c3a2d8d2e1d2
            end=g7g5e2d3
        else
            start=${n}g4e2g1e2d8d2e1d2b4a2c3a2
            end=g8f6c4c5e8d7b2b3
        fi
        echo "$start $n$suffix" >>transport
        echo "$n$suffix" >>permutations
        echo "$n$suffix$end" >>"$order.open"
    done
    case "$order" in
        QNB) extra=${n}d8d2e1d2b4a2a1a2g4e2a2a7a8a7c3e2g8f6c4c5a7a3b2a3 ;;
        N*) extra=${n}b4a2a1a2g4e2a2a7a8a7c3e2d8d2e1d2g8f6c4c5a7a3b2a3 ;;
        *) extra="" ;;
    esac
    if [[ -n $extra ]];then
        echo "$extra" >>"$order.open"
        echo "$extra" >>side
    fi
    ./siblings "$root" "$order.parents" <"$order.open" |sort >"$order.want"
done
gzip -dc "$qa/black.tsv.gz" >inherited
cut -f1 inherited |sort -u >prior
sort -u -- *.want >all
comm -23 all prior >targets
comm -13 all prior >dropped
test ! -s dropped
