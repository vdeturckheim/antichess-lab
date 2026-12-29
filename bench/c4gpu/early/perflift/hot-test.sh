#!/usr/bin/env bash
# Exercise journal changes at one path under the single-writer protocol.
set -euo pipefail
exe=$(realpath "$1")
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cd "$d"
mkdir trees
printf 'x\t8/8/8/8/8/1r6/8/8 w - - 0 2\n' >seed
good='{"outcome":"win","children":[]}'
j=trees/certificates.tsv
# Cross the 4 MiB boundary before the registered key.
awk 'BEGIN{for(i=0;i<90000;i++)print "other\t{\"outcome\":\"win\",\"children\":[]}                 "}' >"$j"
printf 'x\t%s\n' "$good" >>"$j"
cp "$j" original
coproc SESSION { exec "$exe" joined seed seed 2>log; }
pid=$SESSION_PID
in=${SESSION[1]}
out=${SESSION[0]}
step(){
    echo trees >&"$in"
    read -r line <&"$out"
    [[ $(cut -f2 joined/status.tsv) == "$1" ]]
}
step 1
step 1
grep -q 'direct hits 1$' log
printf 'x\t%s\ntruncated' "$good" >>"$j"
step 1
[[ $(tail -c1 "$j"|wc -l) == 1 ]]
: >"$j"
step 0
printf '%s\n' "$good" >trees/x.json
step 1
step 1
step 1
# A loose replacement is provisional until the next pass. Roll it back
# and require the old mapped record to be usable again.
cp "$j" before
printf '%s\n' "$good" >trees/x.json
step 1
cp before "$j"
step 1
# Same-length mutation in a previously validated block must invalidate it.
sed -i 's/"win"/"bad"/' "$j"
echo trees >&"$in"
if read -r line <&"$out";then exit 1;fi
if wait "$pid";then exit 1;else [[ $? == 2 ]];fi
grep -q 'unexpected certificate token' log
# Also reject a superseding row with a different outcome at the same key.
cp original "$j"
coproc AGAIN { exec "$exe" again seed seed 2>replaced; }
pid=$AGAIN_PID
in=${AGAIN[1]}
out=${AGAIN[0]}
echo trees >&"$in"
read -r line <&"$out"
printf 'x\t{"outcome":"loss","children":[]}\n' >>"$j"
echo trees >&"$in"
if read -r line <&"$out";then exit 1;fi
if wait "$pid";then exit 1;else [[ $? == 2 ]];fi
grep -q 'wrong terminal result' replaced
echo 'Resident prefix checks passed.'
