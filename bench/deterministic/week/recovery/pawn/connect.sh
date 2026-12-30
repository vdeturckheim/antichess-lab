#!/usr/bin/env bash
# Compose the White response to 7...Qxa2 in the 7.Qxe8 line.
# --strict rejects a partial assembly. New certificates are manifest/dir pairs.
set -euo pipefail
umask 077
export LC_ALL=C
strict=0
if [[ ${1:-} == --strict ]];then strict=1;shift;fi
(( $#>=4 && ($#-4)%2==0 ))
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
report=$(realpath "$3")
dest=$(realpath -m "$4")
shift 4
mkdir "$dest"
(cd "$report";sha256sum --quiet -c COMPLETE)
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5a2
line=${root}a1a2
bh=${line}c8h3
read -r nh _ <"$p/nh4/manifest"
hole=${nh%g6h4}h6h5
dag(){
    "$b/verify" "$2" <"$1" >"$3"
    "$b/verifybits" "$2" <"$1"|cmp - "$3"
}
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
dag "$p/nh4/manifest" "$p/nh4" "$dest/nh.sign"
cmp "$dest/nh.sign" "$p/nh4/signed"
inputs=("$p/nh4/manifest" "$p/nh4")
while (($#));do
    n=${#inputs[@]}
    awk -v k="$hole" 'NF!=2||$2!=1||index($1,k)!=1{exit 1}END{if(!NR)exit 1}' "$1"
    dag "$1" "$2" "$dest/extra.$n.sign"
    inputs+=("$1" "$2")
    shift 2
done
gzip -dc "$p/nonh5.gz" >"$dest/subtrees"
awk -v k="$line" 'index($1,k)==1&&length($1)==length(k)+4' "$report/all" >"$dest/replies"
dual "$dest/subtrees"
dual "$dest/replies"
awk -v k="$bh" '$2!=1||$1==k{exit 1}END{if(NR!=19)exit 1}' "$dest/replies.sign"
cat "$dest/replies" "$dest/subtrees" >"$dest/trees"
rc=0
JOIN_SELECT=1 "$b/join" "$root" /dev/null "$dest/trees" "$dest/dag" "${inputs[@]}" >"$dest/open" || rc=$?
if ((rc==2));then
    [[ -s $dest/open && ! -e $dest/dag/1.dag ]]
    if ((${#inputs[@]}==2));then
        echo "$hole" |cmp - <(cut -f1 "$dest/open")
    fi
    echo OPEN >"$dest/status"
    cut -f1 "$dest/open"
    if ((strict));then exit 3;fi
elif ((rc==0));then
    [[ ! -s $dest/open && -s $dest/dag/1.dag ]]
    printf '%s\t1\n' "$root" >"$dest/manifest"
    dag "$dest/manifest" "$dest/dag" "$dest/result"
    awk -v k="$root" '$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$dest/result"
    echo WHITE_WIN >"$dest/status"
    cat "$dest/result"
else
    exit "$rc"
fi
