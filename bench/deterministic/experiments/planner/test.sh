#!/usr/bin/env bash
# Linux regression test with no live inputs or lane writes.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
d=$(cd "$p/../.." && pwd)
b=$(realpath "${1:?binary directory}")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
mkdir lane lane/trees lane/trees-joined split plain
cp "$d/openings.txt" roots
"$b/frontier" roots >positions.tsv
cp "$d/results/first-hints.tsv" hints.tsv
touch tried.txt
gzip -dc "$d/results/first.tsv.gz" >known
head -2 known >lane/trees/certificates.tsv
printf 'xd2d4\tpartial' >>lane/trees/certificates.tsv
tail -1 known |cut -f2 >lane/trees-joined/xe2e4.json
awk -F'\t' 'NR==FNR{a[$1]=1;next} $1 in a{
  f=($1=="xe2e4"?"trees-joined/"$1".json":"trees/certificates.tsv#"$1)
  print $1"\t1\t-1\t1\t1\t"f"\t"$2}' known positions.tsv >graph
"$b/harvest" lane graph positions.tsv >base.tsv
cmp known base.tsv
sed '1s/\t1\t/\t-1\t/' graph >bad
"$b/harvest" lane bad positions.tsv >filtered
tail -n +2 known |cmp - filtered
for dir in split plain;do cp roots positions.tsv hints.tsv tried.txt base.tsv "$dir/";done
export BATCH=12 PASSES=2 SLOTS=300000 WORKERS=2 SCREEN_RATIO=32
end=$(( $(date +%s)+900 ))
run(){ STEPS=$1 bash "$p/run.sh" "$b" "$end"; }
(cd split
 touch MIGRATING
 if run 1;then exit 1;fi
 touch PREPARED
 run 1
 cmp base.tsv initial/fresh
 run 2
 test -s step.1/search/deferred.txt
 for name in step.1/tasks.txt step.2/fresh roots;do
     cp "$name" saved
     echo x >>"$name"
     if run 3;then exit 1;fi
     mv saved "$name"
 done
 test ! -d step.3)
(cd plain;run 2)
for name in tasks.txt fresh status.tsv search/deferred.txt;do
    cmp "split/step.2/$name" "plain/step.2/$name"
done
# Verify incremental composition on three short known wins. Feed only
# children, leaving the parent construction to resident.
mkdir -p delta/{initial,step}
(cd delta
 cp ../positions.tsv ../roots ../hints.tsv ../tried.txt .
 touch base.tsv step/tasks.txt
 awk -F'\t' 'length($1)==9' positions.tsv >children
 "$b/graft" ../known children >step/gained
 printf 'close step\n' |"$b/resident" 4 >responses
 "$b/check" <step/fresh >replayed
 awk '$2==1{n++}END{if(n!=3)exit 1}' step/status.tsv)
# A separately requested nested root stays eligible. A follow-up
# created only for its already proven ancestor has no more work.
mkdir -p nested/{initial,query}
(cd nested
 echo xd2d4a7a6 >roots
 "$b/frontier" roots >below
 cat ../positions.tsv below |sort -u >positions.tsv
 cp ../known base.tsv
 touch hints.tsv tried.txt
 printf 'plan query\n' |"$b/resident" 4 >responses
 test -s query/tasks.txt
 touch followup
 printf 'plan query\n' |"$b/resident" 4 >responses
 test ! -s query/tasks.txt)
echo PASS
