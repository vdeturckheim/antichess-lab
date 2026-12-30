#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
mkdir -p past/round.1.fixture/gpu run
seq 1000 >all
run(){
    bash "$p/select.sh" past "$@" run <all >selected
    [[ $(wc -l <selected) == 300 && $(sort -u selected |wc -l) == 300 ]]
}
run 1 white test
cp run/dispatch past/round.1.fixture/
awk 'NR<=270{print $1,1,1,5,(NR==1),96000,1,5,1,1,(NR==2)}' all >past/round.1.fixture/gpu/scores.tsv
run 5 white test
head -300 all|cmp - selected
echo done >past/round.1.fixture/gpu/COMPLETE
for args in '5 black test' '5 white updated' '6 white test' '69 white test';do
    run $args
    head -300 all |cmp - selected
done
run 5 white test
echo '1000 300 268 30'|cmp - run/selection
{ seq 2;seq 271 538;seq 3 32; }|cmp - selected
head -120 all |bash "$p/select.sh" past 5 white test run|sort -n|cmp - <(seq 120)
echo 'PASS side, policy, epoch, age, completion marker, positive and rejected trials, repeat quota and narrow queue'
