#!/usr/bin/env bash
# Compatibility cleanup for already running pre-trap workers, from lane/pull.
# Read only the full bytes of copies and authoritative append-only journals.
set -euo pipefail
umask 077
exec 9>recover.lock
flock -n 9
deadline=${1:?end epoch}
[[ $deadline =~ ^[0-9]+$ && -f ../trees/certificates.tsv && -f ../all.tsv ]]
while (( $(date +%s) < deadline ));do
  if (( $(df -Pk . | awk 'END{print $4}') < 260000000 ));then
    for d in queue.????????;do
      [[ -d $d/private && ! -L $d && ! -L $d/private ]] || continue
      for name in certificates.tsv all.tsv;do
        f=$d/private/$name
        live=../trees/certificates.tsv
        [[ $name != all.tsv ]] || live=../all.tsv
        [[ -f $f && ! -L $f ]] || continue
        stamp=$(stat -c '%i %s %y' "$f") || continue
        size=$(stat -c %s "$f") || continue
        (( size>0 && $(date +%s)-$(stat -c %Y "$f")>1200 && size<=$(stat -c %s "$live") )) || continue
        if nice -n 15 cmp -s -n "$size" "$f" "$live" && [[ $stamp == "$(stat -c '%i %s %y' "$f")" ]];then
          rm -- "$f"
          echo "$(date +%s) $d $name $size"
        fi
      done
    done
  fi
  remaining=$((deadline-$(date +%s)))
  (( remaining>900 )) || break
  sleep 900
done
