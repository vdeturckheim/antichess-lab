#!/usr/bin/env bash
# Replay the known portions of the strategy, including both move orders.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
root=xc2c4b8c6d1a4
bin=${QA4_BIN:-$t}
flags=(-std=c++23 -O3 -I"$d/../../../../..")
if [[ -z ${QA4_BIN:-} ]]; then
    c++ "${flags[@]}" "$d/../../../check.cpp" -o "$bin/check"
    c++ "${flags[@]}" "$d/../../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ "${flags[@]}" "$d/../../a4/siblings.cpp" -o "$t/siblings"
audit() {
    "$bin/check" <"$t/$1.tsv" >"$t/$1.sign"
    "$bin/bits" <"$t/$1.tsv" | cmp - "$t/$1.sign"
    awk -v root="$root" -v tag="$1" '
        $2!=1 || index($1,root)!=1 {exit 1}
        {n+=$3}
        END {if (!NR)exit 1; print tag,NR,"certificates,",n,"nodes"}
    ' "$t/$1.sign"
    cut -f1 "$t/$1.sign" | "$bin/check" --positions |
        awk -v side="$2" '
            side=="promotion" {expected=(length($1)==86?"b":"w"); if ($3!=expected)exit 1; next}
            $3!=side {exit 1}'
}
for tag in black white promotions bridge queen; do
    gzip -dc "$d/$tag.tsv.gz" > "$t/$tag.tsv"
    case $tag in
        black|bridge) audit "$tag" b ;;
        white|queen) audit "$tag" w ;;
        promotions) audit "$tag" promotion ;;
    esac
    cmp "$t/$tag.sign" "$d/$tag.sign"
done
check_edges() {
    "$t/siblings" "$1" "$t/parents" <"$2" |sort >"$t/wanted"
    cut -f1 "$t/$3.sign" |sort |cmp - "$t/wanted"
}
check_edges "$root" "$d/open.txt" black
first=$(sed -n '1p' "$d/joins.txt")
other=$(sed -n '2p' "$d/joins.txt")
# Compare placement, turn, castling and en-passant fields. Quiet clocks
# remain attached to the real prefixes during both complete replays.
"$bin/check" --positions < "$d/joins.txt" |
    awk '{print $2,$3,$4,$5}' |sort -u > "$t/states"
test "$(wc -l < "$t/states")" -eq 1
for tag in black white open; do
    if [[ $tag == open ]]; then
        sed -n "s/^$first/$other/p" "$d/open.txt" > "$t/other.open"
    else
        sed -n "s/^$first/$other/p" "$t/$tag.tsv" > "$t/other-$tag.tsv"
        audit "other-$tag" "${tag:0:1}"
        sed -n "s/^$first/$other/p" "$t/$tag.sign" |cmp - "$t/other-$tag.sign"
    fi
done
check_edges "$other" "$t/other.open" other-black
echo "Unresolved positions in the primary strategy"
"$bin/check" --positions < "$d/open.txt"

# Test how the 5.Na3 obligation splits under the 10...Rc8 choice.
na3=$(head -n1 "$d/open.txt")
base=${na3}b4a2a1a2d7b5c4b5d8d2e1d2c7c6b5c6e8d7c6d7
printf '%s\n' "${base}a8c8d7c8"{b,k,n} > "$t/pending"
cat "$t/bridge.sign" > "$t/rc8.sign"
awk -v k="${base}a8c8" 'length($1)==86 && index($1,k)==1' "$t/promotions.sign" >> "$t/rc8.sign"
check_edges "$na3" "$t/pending" rc8
echo "Unresolved 11th moves under 10...Rc8"
"$bin/check" --positions < "$t/pending"
