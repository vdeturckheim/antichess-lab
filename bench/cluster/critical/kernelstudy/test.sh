#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"
bash "$d/build.sh" owner-rank
install -m755 "$d/../rank.sh" rank.original
install -m755 "$d/rank.sh" rank.prearena
install -m755 "$d/arena.sh" rank.native
g++ -O3 -std=c++20 -mcpu=native "$d/../../../c4gpu/early/perflab/rank-fast.cpp" -o selector
awk 'BEGIN{
    for(i=0;i<1200;i++){
        key=sprintf("x%040d%s%s%s",i,i%2?"g7a1a3a1":"g7c3a3c3",
          i%3?"e6e5":"d7c5",i%5==0?"a1a3":i%5==1?"c3c1":"b2b3")
        fen="8/8/8/8/8/8/8/8 " (i%2?"b":"w") " - - 0 " (1+i%907)
        print key "\t" fen >"children.tsv"
        print key "\t0\t2\t3\t0\t\t" fen >"latest.tsv"
        print substr(key,1,53) "\t0\t1\t1\t0\t\t" fen >"latest.tsv"
        print key, i%11+1, i%17+1, 1, 0 >"estimates"
        print (i*13%79)/79 >"rank.jitter"
    }
}'
cp children.tsv todo.tsv
for owner in a3 c1;do
    echo "$owner" >shared.owner
    for src in ./children.tsv ./todo.tsv;do
        for turn in 1 2 3 4;do
            for n in 1 6 32 100;do
                ./rank.original 49 "$turn" "$n" estimates "$src" rank.jitter >ref
                ./rank.native 49 "$turn" "$n" estimates "$src" rank.jitter >actual 2>diagnostics
                test ! -s diagnostics
                cmp ref actual
            done
        done
    done
done
head -1 children.tsv >one
./rank.original 49 1 9 estimates one rank.jitter >ref
./rank.native 49 1 9 estimates one rank.jitter >actual 2>diagnostics
grep -q 'fallback' diagnostics
cmp ref actual
export RESIDENT_SLOTS=1800000000
touch fill-kd8
for owner in c1 a3 none;do
    if [[ $owner == none ]];then
        width=17
        rm shared.owner
        printf '#!/bin/bash\nif [[ $5 == */todo.tsv ]];then export CASCADE_STATUS=latest.tsv;fi\nexec ./selector "$@"\n' >rank.prearena
    else
        width=49
        echo "$owner" >shared.owner
    fi
    turn=0
    for limit in 180 450 257 120;do
        ./rank.original "$width" "$turn" "$limit" estimates ./todo.tsv rank.jitter >ref
        ./rank.native "$width" "$turn" 120 estimates ./todo.tsv rank.jitter >actual
        cmp ref actual
        test "$(wc -l <actual)" == "$limit"
        ./rank.native "$width" "$turn" 720 estimates ./children.tsv rank.jitter >actual
        test "$(wc -l <actual)" == 720
        RESIDENT_SLOTS=960000000 ./rank.native "$width" "$turn" 120 estimates ./todo.tsv rank.jitter >actual
        test "$(wc -l <actual)" == 120
        ((++turn))
    done
done
rm fill-kd8
./rank.native 17 1 120 estimates ./todo.tsv rank.jitter >actual
test "$(wc -l <actual)" == 120
install -m755 "$d/rank.sh" rank.prearena
echo c1 >shared.owner
printf '#!/usr/bin/env bash\necho bogus\nexit 2\n' >owner-rank
./rank.original 49 1 9 estimates one rank.jitter >ref
./rank.native 49 1 9 estimates one rank.jitter >actual 2>diagnostics
cmp ref actual
echo PASS
