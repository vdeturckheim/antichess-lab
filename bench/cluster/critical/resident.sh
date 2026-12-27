#!/usr/bin/env bash
# Install as search.db with cold, request and server alongside it.
set -euo pipefail
umask 077
mkdir -p .frontier
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/tasks"
if [[ -e cold.only || ! -x ./server || ! -x ./request ]];then
  ./cold "$@" <"$tmp/tasks"
  exit
fi
exec 6>.frontier/start
flock 6
if flock -n .frontier/owner true;then
  rm -f .frontier/socket
  nohup flock -n .frontier/owner ./server </dev/null >>.frontier/log 2>&1 6>&- 7>&- 8>&- 9>&- &
  for i in {1..100};do [[ ! -S .frontier/socket ]] || break;sleep .02;done
fi
exec 6>&-
if ./request "$@" "$tmp";then
  cat "$tmp/out"
else
  echo "cold fallback $(date +%s)" >>.frontier/log
  ./cold "$@" <"$tmp/tasks"
fi
