#!/usr/bin/env bash
# Combine a partial Black strategy with additional independently checked rows.
set -euo pipefail
export LC_ALL=C
umask 077
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
out=$(realpath -m "$2")
shift 2
(( $#%2==0 ))
(cd "$p";sha256sum -c --quiet SHA256SUMS)
mkdir "$out"
f=$p/../../../bridge/f3
root=xc2c4b8c6g2g4
dag(){
    "$b/verify-dag" "$2" <"$1" >"$3"
    "$b/verify-dag-bits" "$2" <"$1" |cmp - "$3"
}
readtrees(){
    gzip -dc "$p/$1.gz" >"$out/$1"
    "$b/check" <"$out/$1" >"$out/$1.sign"
    "$b/bits" <"$out/$1" |cmp - "$out/$1.sign"
}
for name in first support a3;do readtrees "$name";done
mkdir "$out/f3"
gzip -dc "$f/1.dag.gz" >"$out/f3/1.dag"
cut -f1,2 "$f/f6.sign" >"$out/f3.manifest"
dag "$out/f3.manifest" "$out/f3" "$out/f3.sign"
cmp "$f/f6.sign" "$out/f3.sign"
inputs=("$out/f3.manifest" "$out/f3")
export JOIN_SELECT=1
"$b/join" "$root" "$p/seven" "$out/first" "$out/baseline" "${inputs[@]}" >"$out/initial"
[[ ! -e $out/baseline/1.dag ]]
cut -f1 "$out/initial" |sort |cmp - "$p/seven"
a=$(cut -c1-77 "$p/key")
"$b/join" "$a" "$p/key" "$out/a3" "$out/a3line" >"$out/remaining"
[[ ! -e $out/a3line/1.dag ]]
cut -f1 "$out/remaining" |cmp - "$p/key"
while (($#));do
    dag "$1" "$2" "$out/extra.${#inputs[@]}.sign"
    inputs+=("$1" "$2")
    shift 2
done
"$b/join" "$root" "$p/open.keys" "$out/support" "$out/dag" "${inputs[@]}" >"$out/gaps"
if [[ -s $out/dag/1.dag ]];then
    [[ ! -s $out/gaps ]]
    printf '%s\t1\n' "$root" >"$out/manifest"
    dag "$out/manifest" "$out/dag" "$out/sign"
    awk -v k="$root" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$out/sign"
    cp "$out/sign" "$out/VERIFIED"
else
    [[ -s $out/gaps ]]
    if ((${#inputs[@]}==2));then cut -f1 "$out/gaps" |sort |cmp - "$p/open.keys";fi
    echo "Unresolved histories $(wc -l <"$out/gaps")"
fi
