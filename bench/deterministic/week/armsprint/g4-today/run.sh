#!/usr/bin/env bash
# Rebuild the reply sets from legal moves. Never count an unverified candidate.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
root=xc2c4b7b5c4b5d7d6g2g4
x=${root}c8g4f1h3g4e2e1e2
e=${root}c8g4e2e3g4d1e1d1
xb=${x}d8c8h3c8b8c6b5c6a8c8
xt=${x}b8c6b5c6d8c8h3c8a8c8
ec=${e}b8c6b5c6d8c8
# Take rows of the form group and prefix. Generate every legal White option.
{
    echo "fourth ${root}c8g4"
    for move in a2a3 a2a4 b1a3 b1c3 b2b3 b2b4 b5b6 d1a4 d1b3 d1c2 f1h3 f2f4; do
        echo "fifth-$move ${root}c8g4${move}g4e2"
    done
    echo "fifth-e2e3 ${root}c8g4e2e3g4d1"
    echo "Bh3-Qc8 $xb"
    echo "Bh3-Nc6 $xt"
    echo "Bh3-a4 ${xb}a2a4d6d5"
    echo "Bh3-Na3 ${xb}b1a3g7g5"
    echo "Bh3-Na3-promotion ${xb}b1a3g7g5b2b4e8d7c6d7d6d5"
    echo "Bh3-Qf1-promotion ${xb}d1f1e8d7c6d7g8f6"
    echo "Bh3-Qf1-e5 ${xb}d1f1e8d7c6d7g8f6d7c8ne7e5"
    echo "e3-Qc8 $ec"
    echo "e3-Ba6 ${ec}f1a6c8a6"
    echo "e3-a5 ${e}a7a5b5a6b8a6f1a6a8a6"
    echo "e3-a6 ${e}a7a6b5a6b8a6f1a6a8a6"
    echo "a4-Nxe2 ${root}c8g4a2a4g4e2g1e2b8c6b5c6g8f6"
    echo "b3-Nxe2 ${root}c8g4b2b3g4e2g1e2b8c6b5c6g8f6"
} >groups
while read -r group key; do
    echo "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |
        awk -v group="$group" '{print $1 "\t" group}'
done <groups >inputs
cut -d' ' -f2 groups >hints
cut -f1 inputs >keys
unset JOIN_REOPEN JOIN_MATERIAL JOIN_COUNTER JOIN_SKIP WDL_PIECES
JOIN_SELECT=1 "$w/join" --forest "$root" hints trees graph <keys >arms
"$w/verify-dag" graph <arms >signed
"$w/verify-dag-bits" graph <arms |cmp - signed
awk 'NR==FNR{if($2!=1)exit 1; ok[$1]=1;next}
     (($1 in ok)!=$2){exit 1}' signed arms
paste inputs arms | awk -F'\t' '
    $1!=$3 {exit 1}
    $4{covered[$2]++}
    !($2 in total){order[++n]=$2}
    {total[$2]++}
    END{for(j=1;j<=n;j++){g=order[j];print g "\t" 0+covered[g] "\t" total[g]}}
' >coverage
cat coverage
awk '!$2{print $1}' arms >open.keys
