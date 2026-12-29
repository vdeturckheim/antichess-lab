#!/usr/bin/env bash
# Install as rank.native with the old script available as rank.original.
set -euo pipefail
if [[ $# == 6 && -s shared.owner && -x ./owner-rank && ! -e owner.stop ]] && (( $2%4 != 0 ));then
    if [[ $5 == */todo.tsv ]];then export CASCADE_STATUS=latest.tsv;fi
    candidate=$(mktemp)
    trap 'rm -f -- "$candidate"' EXIT
    if ./owner-rank "$@" >"$candidate";then
        cat "$candidate"
        exit 0
    fi
    rm -f -- "$candidate"
    trap - EXIT
    echo "owner selector fallback on wave $2" >&2
fi
exec ./rank.original "$@"
