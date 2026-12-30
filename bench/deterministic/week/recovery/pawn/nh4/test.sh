#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for verifier in verify verifybits; do
    "$bin/$verifier" "$p" <"$p/manifest" |cmp - "$p/signed"
    for bad in truncated trailing illegal; do
        case $bad in
            truncated) sed '$d' "$p/1.dag" >"$tmp/1.dag";;
            trailing) cat "$p/1.dag" "$p/1.dag" >"$tmp/1.dag";;
            illegal) sed '1s/.*/a1a1/' "$p/1.dag" >"$tmp/1.dag";;
        esac
        if "$bin/$verifier" "$tmp" <"$p/manifest" 2>"$tmp/error"; then
            echo "$verifier accepted $bad" >&2
            exit 1
        fi
    done
done
k=$(cut -f1 "$p/manifest")
status=0
"$bin/join" "$k" /dev/null /dev/null "$tmp/open" >"$tmp/gaps" || status=$?
[[ $status == 2 && -s $tmp/gaps && ! -e $tmp/open/1.dag ]]
echo 'Both White DAG checkers and the incomplete join passed'
