#!/usr/bin/env bash
# No tables, search, network or CUDA. A failed probe provides no evidence.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_MATERIAL
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
d=$p/data
e=$p/endings
for f in "$d" "$e";do (cd "$f";sha256sum --quiet -c SHA256SUMS);done
cd "$t"
dual(){
    "$b/check" <"$1" >"$1.sign"
    "$b/bits" <"$1" |cmp - "$1.sign"
}
for f in library support seeded second middle;do
    path=$d/$f.zst
    if [[ $f == middle ]];then path=$e/middle.zst;fi
    zstd -qdc "$path" >"$f"
    dual "$f"
done
awk '{s+=$3}END{if(NR!=9274 || s!=2323080)exit 1}' library.sign
k=$(<"$d/anchor")
for v in seeded:52265 second:58242 middle:53877;do
    printf '%s\t1\t%s\n' "${k}b2b3" "${v#*:}"|cmp - "${v%:*}.sign"
done
r=${k/e8d7/c8d7}
q=${k/e8d7/d8d7}
printf '%s\n' "$r" "${r%????}" "${r%????????}" >parents
"$b/combine" parents support >bishop
dual bishop
printf '%s\t1\t205\n%s\t-1\t204\n%s\t1\t203\n' "${r%????????}" "${r%????}" "$r" |cmp - bishop.sign
cat support seeded >all
dual all
# The Nf6 and Nh6 routes converge. Replay the entire new prefix as well.
sed 's/g8h6b5c6h6g4/g8f6b5c6f6g4/' all >other
dual other
sed 's/g8h6b5c6h6g4/g8f6b5c6f6g4/' all.sign |cmp - other.sign
for pair in "$r,14,1" "$q,12,0" "$k,13,0";do
    IFS=, read -r key win loss <<<"$pair"
    echo "$key"|"$b/check" --positions|"$b/expand"|cut -f1|sort >legal
    [[ $(wc -l <legal) == 19 ]]
    awk -v pos="$key" -v a="$win" -v b="$loss" '
         NR==FNR{moves[$1];next}
         index($1,pos)==1{if(!($1 in moves))exit 1;x+=($2==1);y+=($2==-1)}
         END{if(x!=a||y!=b)exit 1}' legal all.sign
    echo "${key:45:4}  Black $win  White $loss  open $((19-win-loss))"
done
comm -23 legal <(cut -f1 support.sign|sort) |cmp - <(sort "$d/unknown")
mkdir first retry
for pair in first:2 retry:3;do
    dir=${pair%:*}
    m=$e/result${pair#*:}
    for f in "$e/$dir/"*.dag.gz;do
        file=${f##*/}
        gzip -dc "$f" >"$dir/${file%.gz}"
    done
    "$b/verify-dag" "$dir" <"$m" >"$dir.sign"
    "$b/verify-dag-bits" "$dir" <"$m"|cmp - "$dir.sign"
    awk '$2==1{print $1,$5,$6}' "$m"|cmp - <(awk '{print $1,$4,$5}' "$dir.sign")
done
cmp first.sign "$e/verify.signs"
cmp retry.sign "$e/v3"
cut -f1 "$e/result2"|cmp - "$e/endkeys"
cut -f1 "$e/result3"|cmp - "$e/later"
awk '$2==0{print $1}' "$e/result2"|cmp - "$e/later"
cat first.sign retry.sign >verified
cut -f1 verified|cmp - "$e/endkeys"
[[ $(sort -u "$e/endkeys"|wc -l) == 14 ]]
awk '$2!=1{exit 1}{a+=$3;b+=$4;c+=$5}END{printf "%d endgames  %.0f expanded nodes  %d states  %d choices\n",NR,a,b,c}' verified
head -1 "$e/result2" >one
mkdir bad
for mode in short extra illegal duplicate;do
    cp one manifest
    case $mode in
        short) sed '$d' first/1.dag >bad/1.dag ;;
        extra) { cat first/1.dag;echo a1a2; } >bad/1.dag ;;
        illegal) sed '1s/.*/a1a1/' first/1.dag >bad/1.dag ;;
        duplicate) cp first/1.dag bad/1.dag;cp first/1.dag bad/2.dag;cat one >>manifest ;;
    esac
    for reader in verify-dag verify-dag-bits;do
        if "$b/$reader" bad <manifest >/dev/null 2>&1;then echo "accepted $mode";exit 1;fi
    done
done

# Rebuild the full 8.f3 strategy. Withhold the endgames as a negative control.
f=$p/f3
(cd "$f";sha256sum --quiet -c SHA256SUMS)
gzip -dc "$f/graph.gz" >graph
zstd -qdc "$f/trees.zst" >cuts
dual cuts
awk '{s+=$3}END{if(NR!=285 || s!=1314171)exit 1}' cuts.sign
root=$k'f2f3'
"$b/join" "$root" graph cuts none >gaps
[[ $(wc -l <gaps) == 143 && ! -e none/1.dag ]]
"$b/join" "$root" graph cuts part "$e/result2" first >gaps
[[ $(wc -l <gaps) == 114 && ! -e part/1.dag ]]
"$b/join" "$root" graph cuts full "$e/result2" first "$e/result3" retry >gaps
[[ ! -s gaps ]]
gzip -dc "$f/1.dag.gz"|cmp - full/1.dag
for knight in h6 f6;do
    sed "s/g8h6b5c6h6g4/g8$knight""b5c6$knight""g4/" "$f/h6.sign"|cmp - "$f/$knight.sign"
    "$b/verify-dag" full <"$f/$knight.sign" |cmp - "$f/$knight.sign"
    "$b/verify-dag-bits" full <"$f/$knight.sign" |cmp - "$f/$knight.sign"
done
JOIN_SELECT=1 JOIN_MATERIAL=1 "$b/join" "$root" graph cuts chosen "$e/result2" first "$e/result3" retry >gaps
[[ ! -s gaps ]]
"$b/verify-dag" chosen <"$f/h6.sign" >chosen.sign
"$b/verify-dag-bits" chosen <"$f/h6.sign"|cmp - chosen.sign
echo "8.f3 proven for Black in both histories. 14 of the 19 moves after Kxd7 covered."
