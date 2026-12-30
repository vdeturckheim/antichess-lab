#!/usr/bin/env bash
# Usage: dag.sh PACKAGE_DIR PILOT_BIN PRIOR_AUDIT
set -euo pipefail
d=$1
pilot=$2
sourcekey=$(head -n1 "$3/moves12")
stem=d2c3h8h2h1h2g6g5c1g5f8h6g5h6
mkdir stream
for f in "$d/e6.sign" "$d/kf8.sign";do
    name=$(basename "$f" .sign)
    case "$name" in
        e6) tail=${stem}e7e6c3c4 ;;
        kf8) tail=${stem}e8f8h6f8 ;;
        *) exit 1 ;;
    esac
    zstd -qdc "$d/$name.zst" >stream/1.dag
    n=0
    while read -r key;do
        n=$((n+1))
        sed "s/^$sourcekey/$key/" "$f" >stream/sign
        awk -v k="$key$tail" '$1!=k || $2!=-1 {exit 1} END{if(NR!=1)exit 1}' stream/sign
        awk '{print $1 "\t1"}' stream/sign >stream/manifest
        for checker in verify verifybits;do
            "$pilot/white/$checker" stream <stream/manifest |cmp - stream/sign
        done
    done <"$3/moves12"
    test "$n" = 8
    echo "$name passed both verifiers on all eight histories"
done
