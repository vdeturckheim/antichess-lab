#!/usr/bin/env bash
# Rebuild the 7...Qxd2 White win at the original opening history.
set -euo pipefail
export LC_ALL=C
umask 077
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
out=$(realpath -m "$3")
mkdir "$out"
cd "$out"
(cd "$p" && sha256sum --quiet -c SHA256SUMS)
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5d2
kd=${root}e1d2
h5=${kd}h7h5
exitkey=${h5}e8h5h8h5b1c3h5h2h1h2c8h3h2h3a7a6c3b5a6b5a1b1a8a2h3f3a2b2f3f8b2b1f8g8b1c1g8g7c1f1g7e7f1f2e7c7f2e2g1e2b5b4c7a7
verify(){
    for exe in verify verifybits;do
        "$b/$exe" "$1" <"$2" |cmp - "$3"
    done
}
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
printf '%s\t1\n' "$root" |cmp - "$p/manifest"
printf '%s\t1\n' "$exitkey" |cmp - "$p/endgame/manifest"
printf '%s\t1\n' "$h5" >h5.manifest
printf '%s\t1\n' "$kd" >kd.manifest
mkdir endgame
gzip -dc "$p/endgame/proof.gz" >endgame/1.dag
verify endgame "$p/endgame/manifest" "$p/endgame/sign"
gzip -dc "$p/h5hint.gz" >h5hint
gzip -dc "$p/nineteen.gz" >nineteen
dual h5hint
dual nineteen
cmp nineteen.sign "$p/nineteen.sign"

# Coverage is measured at the exact history, with every legal Black reply.
echo "$kd" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
{ awk '$2!=1{exit 1}{print $1} END{if(NR!=19)exit 1}' nineteen.sign
  echo "$h5"
} |sort |cmp - legal
export JOIN_SELECT=1
"$b/join" "$h5" /dev/null h5hint h5 "$p/endgame/manifest" endgame
verify h5 h5.manifest "$p/h5.sign"
"$b/join" "$kd" /dev/null nineteen kd h5.manifest h5
verify kd kd.manifest "$p/kd.sign"
# The choice 8.Kxd2 adds one White decision.
mkdir proof
{ echo e1d2;cat kd/1.dag; } >proof/1.dag
gzip -dc "$p/proof.gz" |cmp - proof/1.dag
verify proof "$p/manifest" "$p/sign"
cp "$p/manifest" "$p/sign" .
# Negative control. Removing ...h5 must leave exactly one missing branch.
rc=0
"$b/join" "$kd" /dev/null nineteen interrupted >missing || rc=$?
[[ $rc == 2 && ! -e interrupted/1.dag ]]
echo "$h5" |cmp - <(cut -f1 missing)
sha256sum sign proof/1.dag nineteen.sign >COMPLETE
cat sign
