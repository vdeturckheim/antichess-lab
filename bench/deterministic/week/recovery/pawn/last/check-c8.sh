#!/usr/bin/env bash
# Verify two direct White wins and reconstruct the exact missing replies.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
out=$(realpath -m "$3")
mkdir "$out"
cd "$out"
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2e8c8
zstd -dcq "$p/trials/c8.zst" |awk -v k="$root" 'length($1)==length(k)+4&&index($1,k)==1' >answers
gzip -dc "$p/h1.gz" >>answers
"$w/check" <answers >sign
"$w/bits" <answers |cmp - sign
printf '%s\t1\t27\n%s\t1\t68619\n' "${root}g2g1" "${root}g2h1" |cmp - sign
rc=0
JOIN_SELECT=1 "$b/join" "$root" /dev/null answers proof >open ||rc=$?
[[ $rc == 2 && ! -e proof/1.dag ]]
printf '%s\n' "$root"{a8c8,g2f1,g2f2,g2h2} |sort |cmp - <(cut -f1 open |sort)
cat sign
