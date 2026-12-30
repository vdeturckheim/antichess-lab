#!/usr/bin/env bash
# Verify the partial White strategy and name the holes. No live service required.
set -euo pipefail
export LC_ALL=C
dest=${EXPORT_TSV:-}
if [[ -n $dest && $dest != /* ]];then dest=$PWD/$dest;fi
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (($#)); then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$here/../../../../.." && pwd)}
    bin=$tmp
    cxx=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cxx[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cxx[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
    "${cxx[@]}" "$repo/bench/frontier/expand.cpp" -o "$bin/expand"
fi
cd "$here/data"
sha256sum --check --strict --quiet SHA256SUMS
cd "$tmp"
d=$here/data
root=xc2c4b8c6d2d4c6d4d1d4

printf '%s\n' xc2c4b8c6d2d4 xc2c4b8c6d2d4c6d4 | "$bin/check" --positions | "$bin/expand" |cut -f1 >forced
printf '%s\n' xc2c4b8c6d2d4c6d4 "$root" |cmp - forced

"$bin/check" --positions <"$d/joins" >positions
awk -F '\t' '
    NF!=2 || length($1)!=93 || seen[$1]++ ||
    $2!~/^4kbnr\/1pp1pp1p\/7p\/8\/8\/7b\/RP1K1P1P\/1N5R b - - [01] 12$/ {exit 1}
    END{if(NR!=3)exit 1}
' positions

# Restore the full history at every occurrence of the shared board.
gzip -dc "$d/roots.tsv.gz" "$d/branch.tsv.gz" >signed
gzip -dc "$d/leaves.tsv.gz" | awk -F '\t' '
    NR==FNR{h[$1];next}
    NF!=2 || length($1)!=97 || !(substr($1,1,93) in h) {exit 1}
    {for (p in h) print p substr($1,94) "\t" $2}
' "$d/joins" - >>signed

"$bin/check" <signed >array
"$bin/bits" <signed |cmp - array
# The tree above the witnesses uses only four-character moves.
awk -v root="$root" '
    NF!=3 || $2!=1 || $3<1 || $1!~/^x([a-h][1-8][a-h][1-8])+$/ ||
    index($1,root)!=1 || seen[$1]++ {exit 1}
    {
        path=$1
        while(length(path)>length(root)) {
            parent=substr(path,1,length(path)-4)
            if(!(path in edges)){edges[path];print parent,path}
            path=parent
        }
    }
' array >edges
cut -d' ' -f1 edges |sort -u >parents
"$bin/check" --positions <parents >states
"$bin/expand" <states >legal
# At every White decision take exactly one legal move. At every Black
# decision account for every legal move by a witness, continuation or hole.
awk -v root="$root" '
    FILENAME=="array"{solved[$1];next}
    FILENAME=="positions"{joins[$1];next}
    FILENAME=="edges"{want[$2];count[$1]++;next}
    FILENAME=="states"{
        if(($1 in solved) || ($1 in parents) || ($3=="w" && count[$1]!=1))exit 1
        parents[$1]=$3
        next
    }
    {
        p=substr($1,1,length($1)-4)
        if(!(p in parents)|| ($1 in legal))exit 1
        legal[$1]
        if($1 in want){delete want[$1];next}
        if(parents[p]=="w")next
        if(p!=root && !(p in joins))exit 1
        print $1
    }
    END{if(length(want)||length(parents)!=length(count))exit 1}
' array positions edges states legal >holes
sort holes |cmp - "$d/open.keys"
if [[ -n $dest ]];then (set -C; LC_ALL=C sort signed >"$dest");fi
awk '{n+=$3}END{print "Verified",NR,"full histories and",n,"proof nodes"}' array
awk -v r="$root" '{if(length($1)==length(r)+4)a++;else b++}
    END{print a,"uncovered replies at 3.Qxd4 and",b,"uncertified continuations below 3...d5"}' holes
