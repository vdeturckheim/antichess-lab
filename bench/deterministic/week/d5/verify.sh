#!/usr/bin/env bash
# Replay proofs, regenerate every legal denominator and close only complete parents.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
data=$(realpath "${2:-$d}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
fail(){ echo "$*" >&2; exit 1; }
children(){ "$bin/check" --positions | "$bin/expand" | cut -f1 | sort; }
replay(){
    "$bin/check" <"$1" >"$1.signs"
    "$bin/bits" <"$1" | cmp - "$1.signs"
}
only(){
    awk -v n="$2" 'NF!=3 || $2!=1 || $3<1 || seen[$1]++ {bad=1}
        END{exit bad || NR!=n}' "$1.signs" || fail "bad $1 sign, count or duplicate"
}
d5=xc2c4d7d5
take=${d5}c4d5
q=${take}d8d5
g4=${q}g2g4
for k in "$take" "$q"; do
    [[ $(children <<<"${k%????}") == "$k" ]] || fail "capture is not forced"
done
children <<<"$q" >third
[[ $(wc -l <third) == 21 ]] || fail "third-move count"
gzip -dc "$data/black.tsv.gz" >black
replay black
only black 17
printf '%s\n' "$q"{d1a4,d1c2,g1h3,g2g4} >exceptions
{ cut -f1 black; cat exceptions; } | sort | cmp - third
{ cat exceptions; cat "$d/open.txt"; } | cmp - <(cut -f1 "$d/probes.tsv")
awk 'NF!=8 || $2!=0 || $7!="open" {exit 1} END{if(NR!=13)exit 1}' "$d/probes.tsv"
echo "White third moves 21. Verified Black wins 17. No Black certificate for Qa4 Qc2 Nh3 g4."

# Each entry records one White choice at a split. The root choice is 3.g4.
# No promotion occurs in this shallow routing layer. The certificate verifier
# handles the full rules including all five promotions within each proof.
awk -v root="$g4" '
    NF!=1 || index($1,root)!=1 || (length($1)-length(root))%8 || seen[$1]++ {exit 1}
    $1!=root {print substr($1,1,length($1)-4)}
    END {if(!seen[root])exit 1}' "$d/choices.txt" >branches
children <"$d/choices.txt" >legal
gzip -dc "$data/white.tsv.gz" >white
replay white
awk 'NF!=6 || ($4!=1 && $4!=0) || $2<1 || $3<0 || $3>16 || $5<0 || $6<0 {exit 1}' "$d/search.tsv"
awk '$4==0{print $1}' "$d/search.tsv" >leaves
awk '$4==1{print $1}' "$d/search.tsv" | cmp - <(cut -f1 black | sort)
only white 310
[[ $(wc -l <branches) == 43 ]] || fail "wrong number of White choices"
cut -f1 white | sort | cmp - leaves
# This multiset equality rules out dangling inputs, ignored siblings and
# duplicates across the three types of edge.
cat leaves branches "$d/open.txt" | sort | cmp - legal
cat "$d/choices.txt" branches >parents
printf '%s\n' "$d5" "$take" "$q" >>parents
"$bin/combine" parents white >derived
replay derived
cat derived.signs white.signs >signs
for k in "$g4" "${g4}c8g4d1a4" "${g4}c8g4d1a4g4e2g1e2"; do
    children <<<"$k" >replies
    count=4; solved=3
    if [[ $k == *g1e2 ]]; then count=3; solved=1; fi
    awk -v k="$k" -v count="$count" -v solved="$solved" '
        NR==FNR{if ($2==1) win[$1]=1;next}{n++;v+=($1 in win)}
        END{print k, "White wins after", v+0, "of", n, "legal Black replies"
            exit n!=count || v!=solved}' signs replies
done
awk -v k="$d5" -v q="$q" -v g="$g4" '$1==k || $1==q || $1==g {exit 1}' signs ||
    fail "unexpected opening result in partial regression"
echo "Replayed $(wc -l <white) White certificates. $(wc -l <"$d/open.txt") frontier gaps. No independently proved result here for 1.c4 d5."
