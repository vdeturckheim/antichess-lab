#!/usr/bin/env bash
# Regenerate the entire position after 30.Rh1 using the four overlapping DAGs.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: join.sh WEEK_BIN KD3_REPLAY_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
here=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
kd3=$(realpath "$2")
mkdir "$3";cd "$3"
base=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1
ng=${base}a4h4h1h4h7g5
kids(){ echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort; }
[[ $(kids "${base}a4h4") == "${base}a4h4h1h4" ]]
[[ $(kids "$ng" |wc -l) == 19 ]]
zstd -dc "$here/../proofs.zst" |awk -v k="$ng" '
    index($1,k)==1 && length($1)==length(k)+4{print;n++}
    $1==k "h4e4g5e4"{print;n++}
    END{if(n!=15)exit 1}' >trees
args=("$kd3/manifest" "$kd3")
for code in rook rh3 rh2;do
    mkdir "$code"
    case "$code" in
        rook) x=h4h1g5f3 ;;
        rh3) x=h4h3g5h3 ;;
        rh2) x=h4h2g3h2 ;;
    esac
    printf '%s\t1\n' "$ng$x" >"$code/manifest"
    zstd -dc "$here/../$code/strategy.zst" >"$code/1.dag"
    args+=("$code/manifest" "$code")
done
"$w/join" "$base" /dev/null trees parent "${args[@]}" >gaps
[[ ! -s gaps ]]
printf '%s\n' a4h4 h7g5 |cmp - <(head -2 parent/1.dag)
printf '%s\t1\n' "$base" >parent/manifest
for t in verify-dag verify-dag-bits;do
    "$w/$t" parent <parent/manifest >"parent/$t.tsv"
done
cmp parent/verify-dag.tsv parent/verify-dag-bits.tsv
awk -v k="$base" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' parent/verify-dag.tsv
cat parent/verify-dag.tsv
