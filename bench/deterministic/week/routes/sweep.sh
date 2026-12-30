#!/usr/bin/env bash
# Search assigned gates and unresolved moves from the proposed strategies
# using the latest local book and a frozen generation from the three peers.
set -euo pipefail
export LC_ALL=C
umask 077
w=$(realpath "$1")
rank=$(<routes.rank)
generation=$2
wave=$3
[[ $rank =~ ^[0-3]$ && $generation =~ ^[a-zA-Z0-9_-]+$ && $wave =~ ^[0-9]+$ ]]
r=mirrors/$generation
[[ -f $r/SHA256SUMS ]]
mkdir -p sweeps
exec 6>sweeps/lock
flock -n 6
dir=$(mktemp -d "sweeps/$wave.XXXXXXXX")
books=(pool.db)
for i in {0..3};do
    if [[ $i != "$rank" ]];then books+=("$r/$i.db");fi
done
readlink routes.current >"$dir/schedule"
cp "$r/SHA256SUMS" "$dir/peers"
{
    cut -f4 current/gates.tsv
    awk -F'\t' 'FILENAME==ARGV[1]{prefix[$2];next}
        $4==0 && $6=="legal"{for(k in prefix)if(index($3,k)==1){print $3;break}}' \
        routes.current/local.tsv routes.current/choices.tsv
} |sort -u >"$dir/keys"
if [[ ! -s $dir/keys ]];then touch "$dir/EMPTY";exit 0;fi
unset LINK_FULL
# Failure or timeout only leaves a pending directory. Import no partial output.
timeout 40 nice -n14 "$w/link" "${LINK_DEPTH:-6}" "${books[@]}" <"$dir/keys" >"$dir/proofs" 2>"$dir/measure"
cut -f1 "$dir/measure"|cmp - "$dir/keys"
awk -F'\t' 'NF!=9{exit 1}$6{print $1"\t"$6"\t"$7}' "$dir/measure" >"$dir/expected"
if [[ -s $dir/proofs ]];then
    "$w/check" <"$dir/proofs"|cmp - "$dir/expected"
    "$w/bits" <"$dir/proofs"|cmp - "$dir/expected"
    "$w/book" pool.db add <"$dir/proofs"
else test ! -s "$dir/expected";fi
zstd -q -1 -T1 --rm "$dir/proofs"
(cd "$dir";sha256sum -- * >SHA256SUMS;touch COMPLETE)
awk '{n+=$3;s+=($6!=0);g+=($6!=0 && length($1)==29)}
    END{print "sweep",NR,n,s+0,g+0}' "$dir/measure"
