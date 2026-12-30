#!/usr/bin/env bash
# Rebuild the profile-16 proof with a restricted set of local tables.
set -euo pipefail
export LC_ALL=C WDL_PIECES=6
unset PREFIX_ABLATION D5_NO_SHARE DISCOUNT BISHOP_FILTER WITNESS_POOL WITNESS_LOG
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
emit=$(realpath "$2")
: "${WDL:?set WDL to the directories with your local files}"
mkdir "$3"
dest=$(realpath "$3")
mkdir "$dest/input"
IFS=: read -ra dirs <<<"$WDL"
while read -r digest file;do
    [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.[gs]tbw$ && $digest =~ ^[a-f0-9]{64}$ ]]
    for d in "${dirs[@]}";do
        if [[ -s $d/$file ]];then
            ln -s "$(realpath "$d/$file")" "$dest/input/$file"
            break
        fi
    done
done <"$p/kc2.sha256"
cd "$dest"
(cd input;sha256sum --quiet --strict -c "$p/kc2.sha256")
export WDL=$dest/input
cut -f1,2 "$p/kc2.sign" >manifest
"$emit" "$(cut -f1 manifest)" 89000000 16 0 >candidate 2>counters
cmp counters "$p/kc2.search"
zstd -qdc "$p/kc2.zst" |cmp - candidate
mv candidate 1.dag
"$w/verify-dag" . <manifest >sign
"$w/verify-dag-bits" . <manifest|cmp - sign
cmp sign "$p/kc2.sign"
cat sign
