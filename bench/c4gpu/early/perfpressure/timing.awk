# Feed only the selected interval of six-column spare-runs/timing rows.
BEGIN{print "samples,full_width,main_ms,aux_ms,tail_ms,min_slack_ms,wide_estimate_ms"}
NF==6 {
    if($5==576)full++
    d=$2-$6
    if(n==0||d<minimum)minimum=d
    main+=$2
    extra+=$6
    tail+=$3
    if($5==576)wide+=$6*4/3
    n++
}
END{
    if(!n||!full)exit 2
    printf "%d,%d,%.2f,%.2f,%.2f,%d,%.2f\n",n,full,main/n,extra/n,tail/n,minimum,wide/full
}
