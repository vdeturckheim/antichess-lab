#!/usr/bin/env bash
# Time from prepared queues to a two-verifier parent certificate.
set -euo pipefail
export LC_ALL=C SCOUT_GROUP=0 SCOUT_PARENTS=0 SCOUT_POLICY=counter128 RESIDENT_SLOTS=480000000
[[ $# == 4 ]] || { echo 'usage: race.sh WEEK_TOOLS OWNER REPLAY_DIR NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
input=$(realpath "$3")
scout=$(realpath "${SCOUT:-$w/scout}")
mkdir -- "$4"
cd "$4"
# Every selected option has at least one unproved child in this fixture.
for p in independent joint;do
    awk -F'\t' 'NR==FNR{n[$5]++; next} n[$5]==1' "$input/$p.list" "$input/$p.list" >"$p.one"
    [[ $(wc -l <"$p.one") == 15 ]]
done
printf 'trial\tpositions\thistories\texpanded\tchildren\tparents\tservice_ms\tscout_us\tverified_us\n' >timing.tsv
for name in ${ORDER:-ione1 jone1 jone2 ione2 i1 j1 j2 i2};do
    case $name in
        i*) p=independent; export SCOUT_SHARE_BOARD=0;;
        j*) p=joint; export SCOUT_SHARE_BOARD=1;;
        *) exit 1;;
    esac
    mkdir "$name"
    (
        cd "$name"
        start=$(date +%s%N)
        case $name in
            *one*) queue="../$p.one";;
            *) queue="$input/$p.list";;
        esac
        "$scout" "$owner" "$w/check" "$w/bits" jobs 22400000 <"$queue"
        awk -F'\t' '{print $5;print substr($5,1,length($5)-4)}' "$queue" |sort -u >parents
        cat "$input/trees" jobs/proofs.tsv >all
        "$w/combine" parents all >closed
        test -s closed
        sed 's/c8h3h1h3a7a2a1a2/a7a2a1a2c8h3h1h3/' closed >other
        cat closed other >both
        "$w/check" <both >checked
        "$w/bits" <both |cmp - checked
        end=$(date +%s%N)
        count=$(awk '$2==1{n++}END{print n/2}' checked)
        awk -v id="$name" -v t="$(((end-start)/1000))" -v n="$count" 'BEGIN{OFS="\t"}
            NR==2{print id,$3,$4,$5,$6,n,$10,$12,t}' jobs/rounds.tsv >>../timing.tsv
    )
    tail -1 timing.tsv
done
