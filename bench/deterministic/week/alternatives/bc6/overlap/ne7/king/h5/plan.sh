# Inspect the search proposals. They do not supply proof witnesses.
zstd -qdc "$d/pilot.zst" >paths
[[ $(wc -l <paths) == 5955 ]]
awk -v size="$n" '
{
    i=size
    while(i<length($1)) {
        parent=substr($1,1,i)
        i+=4
        # Distinguish bishop promotion from the next move on file b.
        if (substr($1,i+1,1) ~ /[qrbnk]/ && substr($1,i+2,1)!~/[1-8]/) ++i
        print parent, substr($1,1,i)
    }
    if(i!=length($1)) exit 2
}' paths | sort -u >edges
cut -d' ' -f1 edges | uniq >starts
"$w/check" --positions <starts >parents
"$w/check" --positions <paths >ends
# Every chosen White vertex needs one continuation. Replay also checks
# the legal moves along all prefixes, including promotion pieces.
awk 'NR==FNR {if ($3=="w") choice[$1]=0; next}
    $1 in choice {choice[$1]++}
    END {for (p in choice) if (choice[p]!=1) exit 1}' parents edges
awk '$3=="b"' parents | "$w/expand" | cut -f1 | sort >answers
awk 'NR==FNR {if ($3=="b") black[$1]=1; next}
    $1 in black {print $2}' parents edges | sort | cmp - answers
# The pilot emits a line for a transposition even when another path
# expands the same board. Count the distinct continuation sites within
# each of the ten searches, preserving every move in each history.
awk -v n="$n" 'NR==FNR {p[substr($1,1,n)" "$2" "$3" "$4" "$5]=1;next}
    !((substr($1,1,n)" "$2" "$3" "$4" "$5) in p){print}' parents ends >leaves
[[ $(wc -l <leaves) == 4757 ]]
awk '{m=split($2,v,/[a-zA-Z]/)-1;count[m]++}
    END{if (count[5]!=666 || count[6]!=4091) exit 1}' leaves
awk -v n="$n" 'NR==FNR {if (FNR>1) expected[$1]=$NF; next}
    {key=substr($1,1,n); if (!(key in expected)) exit 1; expected[key]--}
    END {for (k in expected) if(expected[k]) exit 1}' "$d/pilot.tsv" paths
cut -f1 leaves | sort | cmp - <(zstd -qdc "$d/wdl.zst" | cut -f1 | sort)
