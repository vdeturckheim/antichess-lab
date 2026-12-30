# LC_ALL=C awk -F, -v lo=22 -v hi=30 -f compare.awk production.csv
# For each completed resume slice, select the latest earlier completed restart
# on the same worker, scope, batch width, slot schedule and scout policy.
function abort_run(message){bad=1;print "compare: " message " at record " NR >"/dev/stderr";exit 1}
function record(arm,id,  j){
    rows[arm]++
    for(j=9;j<=28;j++)sum[arm,j]+=value[id,j]
    if(value[id,14]>peak[arm])peak[arm]=value[id,14]
}
function report(arm,  q,s){
    q=sum[arm,10]
    s=sum[arm,15]/1e6
    if(!q||!s)abort_run("empty matched arm")
    printf "%s,%d,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%.3f,%.3f,%.3f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.0f,%.2f\n", \
        arm,rows[arm],q,sum[arm,11],sum[arm,12],sum[arm,13],sum[arm,16],sum[arm,26],sum[arm,27], \
        sum[arm,28],sum[arm,22],s,sum[arm,23]/1000,sum[arm,24]/1e6, \
        100*sum[arm,19]/q,100*sum[arm,20]/q,100*(1-sum[arm,21]/q),100*sum[arm,11]/q, \
        10000*sum[arm,12]/q,10000*sum[arm,26]/q,sum[arm,26]/s,sum[arm,28]/s, \
        peak[arm],sum[arm,18]/1048576
}
BEGIN{
    OFS=","
    if(!lo)lo=22
    if(lane&&lane!="opening"&&lane!="interior")abort_run("expected opening or interior")
    if(!hi)hi=30
}
$1=="worker"&&$2=="slice"&&$28=="fresh_boards"{next}
{
    if(NF!=28||$2!~/^[1-9][0-9]*$/||$2<=last[$1])abort_run("unexpected schema or unordered slices")
    last[$1]=$2
    if($2>hi)next
    if($4~/^(partial|absent)$/){if($2>=lo)pending[$4]++;next}
    if($4!="sealed"||$3!~/^(control|resume)$/||$25!~/^(opening|interior)$/)abort_run("invalid slice")
    if(lane&&$25!=lane){if($2>=lo)other++;next}
    if(!$10){if($2>=lo)empty++;next}
    if($2>=lo)sealed[$3]++
    key=$1 SUBSEP $25 SUBSEP $6 SUBSEP $7 SUBSEP $8
    if(same_mode)key=key SUBSEP $5
    id=$1 "-" $2
    for(j=9;j<=28;j++)value[id,j]=$j
    if($3=="control"){base[key]=id;next}
    if($2<lo)next
    if(!(key in base)){missing++;next}
    prior=base[key]
    if(!used[prior]++)distinct++
    record("control",prior)
    record("resume",id)
    if(pairs) print prior,id >"/dev/stderr"
}
END{
    if(bad)exit 1
    printf "Target %d..%d: %d control, %d resume, %d empty, %d absent, %d partial. Matched %d resume to %d distinct controls, %d unmatched.\n", \
        lo,hi,sealed["control"],sealed["resume"],empty,pending["absent"],pending["partial"],rows["resume"],distinct,missing >"/dev/stderr"
    if(lane)printf "Restricted to %s, skipped %d sealed slices from another lane.\n",lane,other >"/dev/stderr"
    if(!rows["resume"])exit 2
    print "arm,pairs,queries,direct,internal,shallow,confirmed,first_parent,new_reply,fresh_boards,expanded,round_s,service_s,client_s,repeat_path_pct,repeat_board_pct,intra_dup_pct,direct_pct,internal_per10k,first_parent_per10k,first_parent_per_s,fresh_boards_per_s,peak_nodes,archive_mib"
    report("control")
    report("resume")
}
