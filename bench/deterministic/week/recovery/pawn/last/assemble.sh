#!/usr/bin/env bash
# Evaluate White's strategy at 7.Qxe8. A witness below 7...Qxg2 must
# actually replay at its full prefix and connect to the other two branches.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")/.." && pwd)
b=$(realpath "$1")
dest=$(realpath -m "$2")
shift 2
(( $#%2==0 ))
mkdir "$dest"
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8
gap=${root}d5g2
verify(){
    "$b/verify" "$2" <"$1" >"$3"
    "$b/verifybits" "$2" <"$1" |cmp - "$3"
}
mkdir "$dest/kd"
gzip -dc "$p/kd2/proof.gz" >"$dest/kd/1.dag"
verify "$p/kd2/manifest" "$dest/kd" "$dest/kd.sign"
cmp "$dest/kd.sign" "$p/kd2/sign"
verify "$p/qxa2/manifest" "$p/qxa2" "$dest/qa.sign"
cmp "$dest/qa.sign" "$p/qxa2/full.sign"
inputs=("$p/kd2/manifest" "$dest/kd" "$p/qxa2/manifest" "$p/qxa2")
while (($#));do
    awk -v k="$gap" 'NF!=2||$2!=1||index($1,k)!=1{exit 1}END{if(!NR)exit 1}' "$1"
    verify "$1" "$2" "$dest/extra.${#inputs[@]}.sign"
    inputs+=("$1" "$2")
    shift 2
done
rc=0
JOIN_SELECT=1 "$b/join" "$root" /dev/null /dev/null "$dest/proof" "${inputs[@]}" >"$dest/open" || rc=$?
if ((rc==2));then
    [[ -s $dest/open && ! -e $dest/proof/1.dag ]]
    if ((${#inputs[@]}==4));then
        echo "$gap" |cmp - <(cut -f1 "$dest/open")
    fi
    echo OPEN >"$dest/status"
    cat "$dest/open"
elif ((rc==0));then
    [[ ! -s $dest/open && -s $dest/proof/1.dag ]]
    printf '%s\t1\n' "$root" >"$dest/manifest"
    verify "$dest/manifest" "$dest/proof" "$dest/sign"
    awk -v k="$root" '$1!=k||$2!=-1{exit 1}END{if(NR!=1)exit 1}' "$dest/sign"
    echo WHITE_WIN >"$dest/status"
    cat "$dest/sign"
else
    exit "$rc"
fi
