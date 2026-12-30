#!/usr/bin/env bash
# Unpack the exact ordered proposals used to generate each candidate.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: proposals.sh {initial|five|mixed|final} NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
ng=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
k=${ng}h4h2g3h2
echo "$k" >key
case "$1" in
    initial)
        zstd -dc "$here/five.zst" |awk -v h="${k}h5h6g5e6h6h7" 'index($1,h)!=1' >plan
        zstd -dc "$here/six.zst" >>plan
        ;;
    five) zstd -dc "$here/five.zst" >plan ;;
    mixed)
        zstd -dc "$here/five.zst" >five
        head -2 five >plan
        zstd -dc "$here/four.zst" >>plan
        awk -v h="${k}h5h6" 'index($1,h)==1' five >>plan
        ;;
    final) zstd -dc "$here/plan.zst" >plan ;;
    *) echo 'unknown variant' >&2; exit 2;;
esac
awk -v k="$k" 'index($1,k)!=1{exit 1}{n[substr($1,length(k)+1,8)]++}
    END{if(length(n)!=9)exit 1;for(i in n)print i,n[i]}' plan |sort >branches
