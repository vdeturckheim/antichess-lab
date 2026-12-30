#!/usr/bin/env bash
# Verify the archived cut in a private directory. Optional additions are
# full key<TAB>JSON rows for pending positions. Never trust supplied FENs.
set -euo pipefail
umask 077
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
bin=$tmp
if [[ -n "${BISHOP_BIN:-}" ]];then
    bin=$(realpath "$BISHOP_BIN")
else
    c++ -O3 -std=c++23 "$here/../../check.cpp" -o "$bin/check"
    c++ -O3 -std=c++23 -I"$repo" "$here/../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ -O3 -std=c++23 "$here/audit.cpp" -o "$tmp/audit"
extra=
destination=
if (( $# > 1 ));then echo 'usage: verify.sh [additional.tsv]' >&2;exit 2;fi
if (( $# == 1 ));then extra=$(realpath "$1");fi
if [[ -n ${BISHOP_OUT:-} ]];then destination=$(realpath -m "$BISHOP_OUT");fi
cd "$tmp"
verify(){
    "$bin/check" <"$1" >"$1.sign"
    "$bin/bits" <"$1" | cmp - "$1.sign"
}
gzip -dc "$here/proofs.tsv.gz" >seed
verify seed
awk '$2!=1{exit 1} {n+=$3} END{if(NR!=816 || n!=541563)exit 1}' seed.sign
./audit <seed
cmp seed proofs.tsv
for file in coverage holes replies pending targets six;do cmp "$here/$file.tsv" "$file.tsv";done
verify dual.tsv
awk '$2!=1{exit 1} {n+=$3} END{if(NR!=1495 || n!=993886)exit 1}' dual.tsv.sign
[[ ! -s resolved.tsv && $(wc -l <six.tsv) == 6 ]]
cut -f1 pending.tsv | "$bin/check" --positions | cmp - pending.tsv
grep -qx $'xc2c4b7b5c4b5d7d6b5b6a7b6g2g4a8a2\t1\t98' seed.sign
# Keep only the answered siblings on the two selected 5.f3 lines
# and the independent Rxa2 strategy. The six tasks must be unchanged.
mkdir minimal
awk -F'\t' 'FILENAME==ARGV[1]{if($1 !~ /f1g2g4e2g2a8/) k[$1]=1;next}
             length($1)==33 || substr($1,1,length($1)-4) in k' targets.tsv seed >core.tsv
verify core.tsv
awk '{n+=$3} END{exit NR!=36 || n!=11590}' core.tsv.sign
(cd minimal; ../audit <../core.tsv; cmp six.tsv ../six.tsv)
echo '816 compact records, 1495 checked histories, 98-node White win against Rxa2' >&2
if [[ -n $extra ]];then
    verify "$extra"
    awk 'NR==FNR{wanted[$1]=1;next}
         !($1 in wanted){bad=1} END{exit bad}' pending.tsv "$extra.sign"
    cat seed "$extra" | ./audit
    verify dual.tsv
    if [[ -s resolved.tsv ]];then
        verify resolved.tsv
        awk '$1!="xc2c4b7b5c4b5d7d6" || $2!=1 {exit 1} END{if(NR!=1)exit 1}' resolved.tsv.sign
        cat resolved.tsv
    else
        echo "d6 still unresolved" >&2
        cat targets.tsv >&2
    fi
fi
if [[ -n "${destination:-}" ]];then
    mkdir "$destination"
    cp core.tsv coverage.tsv holes.tsv replies.tsv pending.tsv targets.tsv six.tsv dual.tsv \
        dual.tsv.sign proofs.tsv resolved.tsv "$destination/"
fi
