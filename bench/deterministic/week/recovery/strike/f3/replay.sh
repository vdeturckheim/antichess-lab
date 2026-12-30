#!/usr/bin/env bash
# Verify the safety proof without trusting the generating solver.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=${F3_REPO:-$(realpath "$d/../../../../../..")}
[[ $# == 1 || ( $# == 2 && $2 == --rerun ) ]] || { echo "usage: replay.sh NEW_DIRECTORY [--rerun]" >&2;exit 1; }
mkdir -- "$1"
cd "$1"
cxx=(c++ -std=c++23 -O3 -I"$repo")
for name in mail bits;do "${cxx[@]}" "$d/$name.cpp" -o "$name";done
"${cxx[@]}" "$repo/bench/frontier/expand.cpp" -o expand
bash "$repo/bench/deterministic/week/shortcut/build.sh" bin
root=$(cat "$d/root")
base=${root:0:141}
[[ ${root:129:12} == f2f3b3f3g2f3 && ${root:141:16} == h8h3g1h3e7d6f3f4 && ${root: -5} == g2g1k ]]
alt=${base}e7d6f3f4h8h3g1h3${root:157}
zstd -qdc "$d/invariant.zst" >cut
zstd -qdc "$d/proofs.zst" >proofs
check(){
    bin/check <"$1" >"$1.sign"
    bin/bits <"$1" |cmp - "$1.sign"
    awk '$2!=1{exit 1}{n+=$3}END{if(!NR)exit 1;print FILENAME,NR,"wins,",n,"nodes"}' "$1.sign"
}
check proofs
cmp "$d/proofs.sign" proofs.sign
test "$(wc -l <proofs.sign)" -eq 17
for choice in c8d7 e7d8;do
    p=${base}h8h3g1h3$choice
    if [[ $choice == c8d7 ]];then open=bd7;else open=kd8;fi
    echo "$p"|bin/check --positions|./expand|cut -f1|sort >legal
    awk -v p="$p" 'index($1,p)==1{print $1}' proofs.sign >won
    test "$(wc -l <legal)" -eq 12
    test "$(wc -l <won)" -eq 6
    cat won "$d/$open.open"|sort|cmp - legal
done
grep -q "^\(${base}h8h3f1h3\)[[:space:]]" proofs.sign
# Same placement after moving the rook before or after the king.
for key in "$root" "$alt";do
    fork=${key%?????}
    echo "$fork"|bin/check --positions|./expand|cut -f1|sort >legal
    awk -v p="${root%?????}" -v f="$fork" 'index($1,p)==1{print f substr($0,length(p)+1)}' proofs >siblings
    { cut -f1 siblings;echo "$key"; }|sort|cmp - legal
    test "$(wc -l <legal)" -eq 5
    check siblings
    ./mail "$key" <cut >safety
    ./bits "$key" <cut |cmp - safety
    cat safety
done
# A missing invariant must not be accepted.
for f in mail bits;do
    if "./$f" "$root" </dev/null 2>/dev/null;then exit 1;fi
done
if [[ ${2:-} == --rerun ]];then
    "${cxx[@]}" -march=native "$d/make.cpp" -o make
    ./make "$root" >generated
    cmp cut generated
    mkdir jobs
    while read -r id key side cap profile scale depth expanded slots kept pending elapsed;do
        p=jobs/$id
        bin/split "$key" "$side" "$cap" "$profile" "$scale" "$depth" "$p.open" >"$p.tsv" 2>"$p.log"
        cut -d, -f2-5 "$p.log" |cmp - <(echo "$expanded,$slots,$kept,$pending")
        cat "$p.tsv" >>rebuilt
        cat "$p.log" >>fresh.csv
    done <"$d/trials.tsv"
    cmp proofs rebuilt
fi
