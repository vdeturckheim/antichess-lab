#!/usr/bin/env bash
# Single-writer entry point. Never consume the caller's graph on stdin here.
set -eu
if [[ $1 == "$PWD/trees" && -d cache27/inbox && ! -e cache27/STOP ]];then
    for flag in cache27/inbox/proof-round.*;do
        [[ -f $flag ]] || continue
        name=${flag##*/}
        [[ $name =~ ^proof-round\.[a-zA-Z0-9]+$ ]] || continue
        if (cd "$name" && bash ../cache27/install.sh) </dev/null >"$flag.log.tmp" 2>&1;then
            mv "$flag" "cache27/done/$name" || :
        else
            mv "$flag" "cache27/failed/$name" || :
        fi
        mv "$flag.log.tmp" "cache27/done/$name.log" || :
    done
fi
exec ./cache27/original-lift "$@"
