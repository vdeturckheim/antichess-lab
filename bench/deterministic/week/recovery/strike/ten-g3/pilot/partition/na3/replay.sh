#!/usr/bin/env bash
# Fold a nested set of searches back to the exact 16.Na3 history.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]]||{ echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
other=$(cut -f1 "$p/bb5/seed.tsv")
base=${other%a6b5}
key=${base}b1a3
mkdir parts
i=0
add() {
    ((++i))
    printf '%s\t1\n' "$1" >>parts/manifest
    cp "$2" "parts/$i.dag"
}
for f in "$d"/rank*/*/index;do
    src=${f%/index}
    sub=${src#"$d/"}
    bash "$p/unpack.sh" "$f" "$src/archive.zst" "$sub"
    while read -r n k sign rest;do
        [[ $k == "${key}b4a3g1h3h5h3g2h3"* ]]
        add "$k" "$sub/$n.dag"
    done <"$f"
done
# These nine histories transpose after 17.Bb5 Rxb5. Replay on the
# receiving history, without assuming the clocks or ancestors agree.
for rank in 0 1 2 3;do
    r=rank$rank
    src=$p/bb5/$r
    bash "$p/unpack.sh" "$src/index" "$src/archive.zst" "other/$r"
    while read -r n k sign rest;do
        prefix=${other}h5b5b1a3b4a3
        if [[ $k == "$prefix"* ]];then
            add "${key}b4a3a6b5h5b5${k#"$prefix"}" "other/$r/$n.dag"
        fi
    done <"$src/index"
done
[[ $i == 254 ]]
for s in "$d"/extra*/request.tsv;do
    [[ -f "$s" ]] ||continue
    zstd -qdc "${s%/*}/win.zst" >extra.dag
    add "$(cut -f1 "$s")" extra.dag
done
"$w/verify-dag" parts <parts/manifest >parts/sign
"$w/verify-dag-bits" parts <parts/manifest |cmp - parts/sign
cut -f1 parts/sign |cmp - <(cut -f1 parts/manifest)
cat "$d"/rank*/proofs.tsv >trees
"$w/check" <trees >checks
"$w/bits" <trees |cmp - checks
awk -v k="${key}b4a3" 'index($1,k)!=1||$2!=1{exit 1}END{if(NR!=14)exit 1}' checks
zstd -qdc "$d/plan.zst" >paths
JOIN_SELECT=1 "$w/join" "$key" paths trees parent parts/manifest parts >gaps
test ! -s gaps
printf '%s\t1\n' "$key" >parent/manifest
"$w/verify-dag" parent <parent/manifest >sign
"$w/verify-dag-bits" parent <parent/manifest |cmp - sign
awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' sign
cmp sign "$d/result.tsv"
zstd -qdc "$d/win.zst" |cmp - parent/1.dag
cat sign
touch VERIFIED
