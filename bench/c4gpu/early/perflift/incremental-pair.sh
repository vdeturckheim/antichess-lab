#!/usr/bin/env bash
# In a live worker, using inc1 built by incremental.sh. Only reads live inputs.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
umask 077
mkdir "$1"
cd "$1"
mkdir trees joined
cp ../seed .
cp -L ../lift.base single
cp ../inc1 inc
cp ../trees-joined/lift.memo joined/
for i in {1..8};do
  files=(../all.tsv ../trees/certificates.tsv)
  before=$(stat -c '%i %s %y' "${files[@]}")
  cp --reflink=auto ../trees/certificates.tsv trees/
  cp ../all.tsv .
  if [[ $before == "$(stat -c '%i %s %y' "${files[@]}")" ]];then touch stable;break;fi
done
test -e stable
/usr/bin/time -f '%e %M' -o baseline ./single trees joined seed <all.tsv 2>base.log
mv joined reference
coproc ENGINE { exec ./inc joined seed all.tsv 2>inc.log; }
pid=$ENGINE_PID
trap 'kill "$pid" 2>/dev/null || :' EXIT
for i in 1 2 3;do
  echo trees >&"${ENGINE[1]}"
  read -r row <&"${ENGINE[0]}"
  echo "$row" |tee -a times
  diff -qr --exclude=lift.memo reference joined >"check$i"
  if ((i==2));then
    # Damage a derived file in the isolated copy. Rebuild it on next refresh.
    key=$(awk -F'\t' '$6=="joined/"$1".json"{print $1;exit}' joined/status.tsv)
    if [[ -n $key ]];then echo corrupt >"joined/$key.json";fi
  fi
done
cat baseline
tail -4 inc.log
touch passed
