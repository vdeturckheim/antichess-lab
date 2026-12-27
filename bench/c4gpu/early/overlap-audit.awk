# awk -F '\t' -f overlap-audit.awk spare-runs/round.*/imported latest.tsv
# Count distinct imported keys present in the last completed status snapshot.
# Also count their immediate parents with checked joined strategies.
FILENAME!=ARGV[ARGC-1] {
    if(!($1 in imported)){
        imported[$1]=1
        move=($1~/[18][nbrqk]$/ ? 5 : 4)
        parent[substr($1,1,length($1)-move)]=1
    }
    next
}
$2!=0 && ($1 in imported) { ++accepted; if(($7~/ w /)==($2==1)) ++white }
$2!=0 && ($1 in parent) && $6~/\.json$/ { ++joined }
END {
    print "imported",length(imported),"resolved",accepted+0,"white wins",white+0,"joined parents",joined+0
}
