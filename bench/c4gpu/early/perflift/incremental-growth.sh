#!/usr/bin/env bash
# From an isolated, passed incremental-pair directory. Append a second capture.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
umask 077
test -e passed
test ! -e growth
mkdir growth
coproc ENGINE { exec ./inc joined seed all.tsv 2>growth/log; }
pid=$ENGINE_PID
trap 'kill "$pid" 2>/dev/null || :' EXIT
request(){
  echo trees >&"${ENGINE[1]}"
  read -r row <&"${ENGINE[0]}"
  echo "$row" |tee -a growth/times
}
request
for i in {1..12};do
  files=(../all.tsv ../trees/certificates.tsv)
  before=$(stat -c '%i %s %y' "${files[@]}")
  cp --reflink=auto "${files[@]}" growth/
  if [[ $before == "$(stat -c '%i %s %y' "${files[@]}")" ]];then touch growth/stable;break;fi
done
test -e growth/stable
for f in all.tsv trees/certificates.tsv;do
  next=growth/$(basename "$f")
  test "$(stat -c %s "$next")" -gt "$(stat -c %s "$f")"
  head -c "$(stat -c %s "$f")" "$next" |cmp - "$f"
  mv "$next" "$f"
done
request
mv joined candidate
mv reference joined
/usr/bin/time -f '%e %M' -o growth/baseline ./single trees joined seed <all.tsv 2>growth/base.log
diff -qr --exclude=lift.memo joined candidate >growth/check
tail -3 growth/log
cat growth/baseline
touch growth/passed
