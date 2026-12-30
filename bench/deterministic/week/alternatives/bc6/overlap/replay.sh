#!/usr/bin/env bash
# Check every recorded win at both move orders. Produce private work files only in a new directory.
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN WDL
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
x=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2b7b5c4b5c8a6b5a6c7c5d2c3
y=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3b7b5c4b5c8a6b5a6
printf '%s\n' "$x" "$y" | "$w/check" --positions >both
cut -f2 both | awk 'NR==1{b=$1; if($5!=1)exit 1}NR==2{if($1!=b||$5!=0)exit 1}$2!="b"||$3!="-"||$4!="-"||$6!=11{exit 1}END{if(NR!=2)exit 1}'
children(){ echo "$1" | "$w/check" --positions | "$w/expand" | cut -f1 | sort; }
: >source
for t in root e5 g3 f6 be;do
    zstd -qdc "$d/$t.zst" >"$t.trees"
    awk '$5==1{print $1}' "$d/$t.scores" | sort | cmp - <(cut -f1 "$t.trees" | sort)
    cat "$t.trees" >>source
done
mkdir cuts
i=0
for s in "$d"/*.sign;do
    ((++i))
    zstd -qdc "${s%.sign}.zst" >"cuts/$i.dag"
    cat "$s" >>signed
    cut -f1 "${s%.sign}.pilot" | cmp - <(cut -f1 "$s")
done
for k in "$x" "$y";do
    tag=${k:61:4}
    mkdir "$tag";cd "$tag"
    sed "s/^$x/$k/" ../source >trees
    "$w/check" <trees >checked
    "$w/bits" <trees | cmp - checked
    awk -v k="$k" 'index($1,k)!=1||$2!=1{exit 1}' checked
    sed "s/^$x/$k/" ../signed >expected
    cut -f1,2 expected >manifest
    for tool in verify verifybits;do
        "$white/$tool" ../cuts <manifest | cmp - expected
    done
    a=${k}e7e5b1a3
    b=${a}d8g5g2g3
    c=${b}g5e3f2e3
    alt=${b}g5g3f2g3
    f=${c}f7f6g1h3
    g=${f}h7h6f1e2
    printf '%s\n' "$c" "$alt" | "$w/check" --positions |cut -f2|uniq >same
    [[ $(wc -l <same) == 1 ]]
    names=(root e5 queen g3 recapture f6 be)
    bases=("$k" "$a" "$b" "$c" "$alt" "$f" "$g")
    for j in "${!names[@]}";do
        n=${names[j]}
        children "${bases[j]}" >"$n.keys"
        if [[ -s "$d/$n.scores" ]];then
            sed "s/^$x/$k/" "$d/$n.scores"|cut -f1|sort|cmp - "$n.keys"
        fi
        cat "$n.keys" >>all
    done
    printf '%s\n' "${b}g5e3" "${b}g5g3" |cmp - queen.keys
    "$white/join" --forest "$k" all trees strategies manifest ../cuts <all >status
    cut -f1 status |cmp - all
    "$white/verify" strategies <status >wins
    "$white/verifybits" strategies <status |cmp - wins
    awk '$2==1{print $1}' status|cmp - <(cut -f1 wins)
    awk '$2!=1{exit 1}' wins
    for n in "${names[@]}";do
        awk -v n="$n" 'FILENAME==ARGV[1]{ok[$1]=1;next}
            $1 in ok{a++;next}{missing=missing" "substr($1,length($1)-3)}
            END{print n" "(a+0)" "FNR missing}' wins "$n.keys" >>coverage
    done
    cat coverage
    cd ..
done
cmp b7b5/coverage c7c5/coverage
sed "s/^$x/$y/" b7b5/wins | cmp - c7c5/wins
cmp <(sed "s/^${x}e7e5b1a3d8g5g2g3g5e3f2e3/C/" b7b5/wins|grep '^C....[[:space:]]') <(sed "s/^${x}e7e5b1a3d8g5g2g3g5g3f2g3/C/" b7b5/wins|grep '^C....[[:space:]]')
cmp both "$d/both"
cmp b7b5/coverage "$d/coverage"
cmp b7b5/wins "$d/wins"
# The replayed answer to Qxg3 actually uses the h-pawn. The f-pawn
# recapture is a separate, partially covered position.
for tag in b7b5 c7c5;do
    row=$(awk '$1~/d8g5g2g3g5g3$/&&$2==1{print NR}' "$tag/status")
    [[ $(head -1 "$tag/strategies/$row.dag") == h2g3 ]]
done
