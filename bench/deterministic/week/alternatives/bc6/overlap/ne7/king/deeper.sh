# Run by replay.sh from its fresh output directory.
for name in black knight promotion; do
    zstd -qdc "$d/$name.zst" >"$name"
    "$w/check" <"$name" >"$name.sign"
    "$w/bits" <"$name" | cmp - "$name.sign"
    cmp "$name.sign" "$d/$name.tsv"
done
awk '$2!=1{exit 1} END{if (NR!=48) exit 1}' knight.sign
awk '$2!=-1{exit 1} END{if (NR!=6) exit 1}' promotion.sign
g5=${src}e7d5c4d5g7g5
moves <<<"$g5" | cmp - <(printf '%s\n' "${g5}d5d6" "${g5}d5e5")
for s in d5d6f8d6 d5e5d6e5; do
    r=$g5$s
    moves <<<"${r%????}" | cmp - <(echo "$r")
    [[ $(moves <<<"$r" | wc -l) == 16 ]]
    awk -v r="$r" -v v="$s" '
        index($1,r)==1 {
            if(v=="d5e5d6e5" && $2==1) print substr($1,length(r)+1)
            else if(v=="d5d6f8d6" && $2==-1) print substr($1,length(r)+1,length($1)-length(r)-4)
            else exit 1
        }' black.sign | sort | cmp - <(printf '%s\n' a3b5 a3c4 a7a8q a7a8r g1f3 g1h3 h2h3 h2h4)
done
for i in 3 4 5 6 7; do
    zstd -qdc "$d/$i.dag.zst" >"$i.source"
done
mkdir deeper
i=0
for a in g8 e6 e8 f6 g6; do
    p=${k}f7${a}a6a7${a}f7c3c4
    sed "s/^${src}/$p/" knight >knight.alias
    trees knight.alias
    sed "s/^${src}/$p/" "$d/nc2.tsv" >>deeper.expected
    b=group-$a
    mkdir "$b"
    j=0
    for m in 3 4 5 6 7; do
        i=$((i+1))
        j=$((j+1))
        ln "$m.source" "deeper/$i.dag"
        ln "$m.source" "$b/$j.dag"
    done
    sed "s/^${src}/$p/" "$d/nc2.tsv" | cut -f1,2 >"$b/manifest"
    cat "$b/manifest" >>deeper/manifest
    sed "s/^${src}/$p/" siblings knight >"$b/parts"
    rc=0
    "$white/join" "${p}e7d5" /dev/null "$b/parts" "$b/join" "$b/manifest" "$b" >"$b/gaps" || rc=$?
    [[ $rc == 2 && ! -e "$b/join/1.dag" ]]
    sort "$b/gaps" | cmp - <(sed "s/^${src}/$p/" "$d/open.tsv")
done
[[ $i == 25 ]]
for verifier in verify verifybits; do
    "$white/$verifier" deeper <deeper/manifest >"deeper.$verifier"
    cmp "deeper.$verifier" deeper.expected
done
while read -r h rest; do
    moves <<<"$h" | sed "s/^$h//" | cmp - <(printf '%s\n' a7b8{b,k,n,q,r})
    awk -v h="$h" 'index($1,h)==1{print substr($1,length(h)+1,5)}' promotion.sign | sort | cmp - <(printf '%s\n' a7b8{b,q,r})
done <"$d/open.tsv"
cat "$d/open.tsv"
