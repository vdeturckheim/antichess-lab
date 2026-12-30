#!/usr/bin/env bash
# Pool White decisions by board to build a single candidate. Different
# clocks, repetitions or a bad choice can still invalidate the result.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
p=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
mkdir "$2"
cd "$2"
root=$(cat "$p/../root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6e7
mkdir inputs
zstd -qdc "$p/strategy.tar.zst" |tar -xf - -C inputs
zstd -qdc "$p/extras.tar.zst" |tar -xf - -C inputs
cp "$p/manifest" manifest
i=$(wc -l <manifest)
for pack in "$p"/{later,after-a5}/????;do
    [[ -d $pack ]] || continue
    cut -f1,2 "$pack/verify.tsv" >>manifest
    i=$((i+1))
    test -s "inputs/$i.dag"
done
[[ $i == 35 ]]
/usr/bin/time -f '%e\t%M' -o merge.time "$white/join" "$root" /dev/null "$p/checked/device.tsv" candidate manifest inputs >holes
[[ ! -s holes ]]
printf '%s\t1\n' "$root" >candidate/manifest
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$v.time" "$white/$v" candidate <candidate/manifest >"$v.tsv"
done
cmp verify.tsv verifybits.tsv
awk -v k="$root" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' verify.tsv
zstd -q -8 -c candidate/1.dag >merged.zst
cat verify.tsv
