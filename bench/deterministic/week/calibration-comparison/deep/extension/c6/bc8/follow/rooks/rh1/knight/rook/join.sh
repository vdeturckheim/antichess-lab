#!/usr/bin/env bash
# Optional compression of the entire parent into a single, independently checked DAG.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: join.sh WEEK_BIN REGEN_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
replay=$(realpath "$2")
target=$(realpath -m "$3")
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5h4h1g5f3
args=()
for name in g1 h4 e1 h2;do
    args+=("$replay/$name/manifest" "$replay/$name/verified")
done
zstd -dc "$here/../proofs.zst" |awk -v k="$k" 'index($1,k)==1 && (length($1)==length(k)+4||$1==k "c3d4f3d4"){print;n++} END{if(n!=15)exit 1}' >"$replay/trees"
"$week/join" "$k" /dev/null "$replay/trees" "$target" "${args[@]}"
cd "$target"
printf '%s\t1\n' "$k" >manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
awk -v k="$k" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify-dag.tsv
cat verify-dag.tsv
sha256sum 1.dag
cmp verify-dag.tsv "$here/sign"
zstd -dc "$here/strategy.zst" |cmp - 1.dag
