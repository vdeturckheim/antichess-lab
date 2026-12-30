#!/usr/bin/env bash
# Regenerate the public and deep samples from the pinned input list.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: collect.sh TOOLS BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3"
out=$(realpath "$3")
cd "$d/../.."
mapfile -t files <"$d/sources"
awk '{for(i=1;i<=NF;i++)if($i~/^xc2c4[a-h1-8kqrn]+$/&&length($i)>41&&index($i,"d1c2")==0)print $i}' "${files[@]}" | sort -u >"$out/keys"
"$w/join" --safe <"$out/keys" | "$bin/select" >"$out/public.keys"
cmp "$out/public.keys" "$d/public.keys"
awk '$3 || $2>=4 || ($2==3 && ++n<=40)' "$out/public.keys" >"$out/deeper.keys"
cmp "$out/deeper.keys" "$d/deeper.keys"
awk 'NR==FNR {if ($2=="control" && $8==0 && $12>0) blocked[$1]=1;next}
    $1 in blocked' "$d/live.tsv" "$d/live.keys" >"$out/blocked.keys"
cmp "$out/blocked.keys" "$d/blocked.keys"
echo 'PASS public selection, deeper subset and blocked subset'
