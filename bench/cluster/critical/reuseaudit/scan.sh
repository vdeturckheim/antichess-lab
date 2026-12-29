#!/usr/bin/env bash
# Use a fresh private directory. Results stay here unless explicitly staged.
set -euo pipefail
umask 077
lane=$(realpath "$1")
tool=$(realpath "$2")
case "$3" in
  kd8) db="$lane/share2";;
  d6) db="$lane/book";;
  *) echo "expected kd8 or d6" >&2; exit 2;;
esac
[[ $# == 3 || ( $# == 4 && $4 == --stage ) ]]
[[ -x $tool && -s $db/index.bin && -s $lane/trees/certificates.tsv ]]
mkdir result
cd result
copyInput(){
    local file=$1 out=$2 before
    for ((i=0;i<8;i++)); do
        before=$(stat -c '%i %s %y' "$file")
        cp --reflink=auto "$file" "$out"
        if [[ -s $out && "$before" == "$(stat -c '%i %s %y' "$file")" ]];then return 0;fi
        sleep 1
    done
    return 1
}
trap 'rm -f index.bin todo.tsv' EXIT
copyInput "$db/index.bin" index.bin
copyInput "$lane/trees-joined/todo.tsv" todo.tsv
[[ $(tail -c1 todo.tsv |wc -l) == 1 ]]
ALTERNATE_ONLY=1 "$tool" index.bin "$lane/trees/certificates.tsv" <todo.tsv >matches.tsv 2>counts
cat counts
cut -f2- matches.tsv >proofs.tsv
wc -l proofs.tsv
if [[ ${4:-} == --stage && -s proofs.tsv ]];then
    [[ -x $lane/stage-incoming && -d $lane/incoming ]]
    stage=$(mktemp -d "$lane/incoming/.reuse.XXXXXXXX")
    while IFS=$'\t' read -r key json;do
        [[ $key =~ ^x[a-h1-8nrbqk]+$ && ${#key} -le 216 ]] || continue
        [[ $3 == kd8 && $key == xe8d8* || $3 == d6 && $key == xc2c4b7b5c4b5d7d6* ]] || exit 3
        [[ ! -e $lane/trees/$key.json && ! -e $lane/incoming/$key.json ]] || continue
        printf '%s\n' "$json" >"$stage/$key.json"
        ln "$stage/$key.json" "$lane/incoming/$key.json" 2>/dev/null ||
            [[ -s $lane/incoming/$key.json || -s $lane/trees/$key.json ]]
        rm "$stage/$key.json"
    done <proofs.tsv
    rmdir "$stage"
fi
