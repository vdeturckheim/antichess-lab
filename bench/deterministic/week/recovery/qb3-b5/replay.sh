#!/usr/bin/env bash
# Regenerate the choices on every arm and recheck both complete opening histories.
set -euo pipefail
export LC_ALL=C
unset WDL WDL_PIECES JOIN_COUNTER JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT
[[ $# == 2 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/../next16/replay.sh" "$w" seed
head -6 "$d/initial" |cut -c1-37 |cmp - seed/b3.queen.open
"$w/check" --positions <seed/b3.queen.open |"$w/expand"|cut -f1|sort -u >choices
"$w/check" --positions <choices|"$w/expand"|cut -f1|sort -u >responses
test "$(wc -l <choices)" = 13
test "$(wc -l <responses)" = 63
for r in 0 1 2 3;do
    s=$d/$r
    awk -v r="$r" '(NR-1)%4==r' responses >assigned
    cut -f2 "$s/stats" |cmp - assigned
    cut -d, -f1 "$s/cpu.csv" |cmp - assigned
    cut -f1 "$s/scores.tsv" |sort |cmp - assigned
    for name in trees gpu;do
        zstd -qdc "$s/$name.zst" >part
        "$w/check" <part >signs
        "$w/bits" <part|cmp - signs
        awk 'NR==FNR{p[$1]=1;next}
            !(substr($1,1,45) in p)||$2!=1{exit 1}' assigned signs
        if [[ $name == gpu ]];then
            cmp signs "$s/gsigns"
            awk '$5!=0{print $1,$5}' "$s/scores.tsv"|sort >pred
            awk '{print $1,$2}' signs|sort |cmp - pred
        else
            awk 'FILENAME==ARGV[1]{need[$2]=$3;left[$2]=$4;next}
                FILENAME==ARGV[2]{need[substr($1,1,45)]--;next}
                {left[substr($1,1,45)]--}
                END{for(k in need)if(need[k]||left[k])exit 1}' "$s/stats" signs "$s/gaps"
        fi
        cat part >>raw
    done
done
awk '!seen[$1]++' raw >extras
b=xc2c4b8c6d1b3b7b5b3b5
a=xc2c4b8c6d1a4b7b5a4b5
cat "$d"/{0,1,2,3}/gaps >supplement
for side in b3 a4;do
    mkdir "$side";cd "$side"
    dest=$b
    if [[ $side == a4 ]];then dest=$a;fi
    root=${dest:0:13}
    cat "../seed/$side.queen" >support
    sed "s/^$b/$dest/" ../extras >>support
    "$w/check" <support >signs
    "$w/bits" <support|cmp - signs
    awk -v root="$root" 'index($1,root)!=1||$2!=1{exit 1}' signs
    cut -f1 support >paths
    sed "s/^$b/$dest/" ../supplement >>paths
    JOIN_SELECT=1 "$w/join" --forest "$root" paths support arms <"../seed/$side.queen.open" >manifest
    awk 'NF!=3||$2!=(NR>2)||$3!=(NR>2?0:2){exit 1}END{if(NR!=6)exit 1}' manifest
    cut -f1 manifest|cmp - "../seed/$side.queen.open"
    "$w/verify-dag" arms <manifest >wins
    "$w/verify-dag-bits" arms <manifest |cmp - wins
    awk 'NF!=6||$2!=1{exit 1}END{if(NR!=4)exit 1}' wins
    cut -f1 wins |cmp - <(tail -4 "../seed/$side.queen.open")
    JOIN_SELECT=1 "$w/join" "$root" paths support plan >missing
    test ! -e plan/1.dag
    awk '$2!="missing"{exit 1}{print $1}' missing |cmp - <(sed "s/^$b/$dest/" "$d/keys")
    cat wins
    cd ..
done
touch COMPLETE
