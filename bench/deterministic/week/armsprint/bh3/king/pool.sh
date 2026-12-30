#!/usr/bin/env bash
# Reuse local WDL and DTZ files missed by another search process.
# No table is accepted as a proof. Never point this at a shared output.
set -euo pipefail
export LC_ALL=C
(( $#>=2 )) || { echo 'usage: pool.sh NEW_DIR LOCAL_TABLE_DIR... <finish.log' >&2; exit 2; }
dest=$1
shift
mkdir -- "$dest"
dest=$(realpath "$dest")
mkdir "$dest/tables"
# The probe log can contain arbitrary diagnostics. Only use exact material
# names, with a complete extension, as basenames for the links.
awk -F '\t' '$1=="MISSING" && NF==2 && $2~/^[KQRBNP]+v[KQRBNP]+\.[gs]tb[wz]$/ {print $2}' |
    sort -u >"$dest/requested"
for dir in "$@";do
    root=$(realpath -e "$dir")
    [[ -d $root ]]
    find "$root" -xdev -type f \( -name '*.gtb[wz]' -o -name '*.stb[wz]' \) -printf '%f\t%s\t%p\0'
done |awk -F '\t' -v names="$dest/requested" '
    BEGIN{while((getline s<names)>0)wanted[s]=1;close(names);RS="\0"}
    # Reject truncated downloads. A file of plausible length remains an
    # untrusted input to the proposal generator.
    NF==3 && ($1 in wanted) && $2>=16 && $2%64==16 && !used[$1]++{
        printf "%s%c%s%c",$1,0,$3,0
    }' |while IFS= read -r -d '' name && IFS= read -r -d '' path;do
    ln -s -- "$path" "$dest/tables/$name"
done
(
    cd "$dest/tables"
    find . -type l -printf '%f\n' |sort >../found
    comm -23 ../requested ../found >../missing
    xargs -r sha256sum -- <../found >../checksums
    wc -l ../requested ../found ../missing
)
