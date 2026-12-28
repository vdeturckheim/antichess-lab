#!/usr/bin/env bash
# Run after at least one complete cycle on either side of the sizing change.
set -euo pipefail
[[ $1 =~ ^[ABCD]$ ]]
read -r boundary _ <fill.before
n=${2:-4}
[[ $n =~ ^[1-9][0-9]*$ ]] && ((n%4==0))
for ((i=boundary-n;i<=boundary+n;i++));do
  ((i!=boundary)) || continue
  test -e "waves/$i/complete"
  if ((i<boundary));then window=before;else window=after;fi
  count=$(wc -l <"waves/$i/deep")
  file="waves/$i/focus/job0000"
  [[ ! -e waves/$i/focus/job0001 && $(wc -l <"$file.score") == "$count" ]]
  result=$(awk -v w="$i" '$1==w{print $2","$3","$4","$5","$6","$7}' methods/rewards)
  test -n "$result"
  awk -F, -v info="$1,$window,$i,$result" -v count="$count" '
    END{if(length($9)!=$10||$10>count||count*$1>1800000000)exit 2
        print info","count","$10","$1","$5","$6","$7}' "$file.csv"
done
