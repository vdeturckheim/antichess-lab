#!/usr/bin/env bash
# Run from a worker directory. Read only sealed GPU artifacts on Linux.
# The output has no move histories, hostnames or filesystem paths.
set -euo pipefail
export LC_ALL=C
worker=$1
first=$2
last=$3
bin=$(realpath "$4")
[[ $worker =~ ^[A-Za-z0-9_-]+$ && $first =~ ^[1-9][0-9]*$ && $last =~ ^[1-9][0-9]*$ ]]
((first<=last && last-first<40))
for ((i=first;i<=last;i++));do
    d=gpu/$(printf %07d "$i")
    arm=control
    if [[ -f $d/CONTINUATION ]];then arm=resume;fi
    if [[ ! -f $d/SEALED ]];then
        if [[ -d $d ]];then echo "partial $i $arm";else echo "absent $i unknown";fi
        continue
    fi
    (
        cd "$d"
        sha256sum -c --quiet --strict SHA256SUMS
        sha256sum -c --quiet --strict summary.sha256
        read -r seed mode width caps policy <settings
        ((seed==i+19))
        [[ $caps =~ ^[0-9,]+$ && $policy =~ ^[a-z0-9]+$ ]]
        caps=${caps//,/+}
        read -r rounds queries solved raised shallow maxnodes us < <(
            awk 'NR>1{n+=$4;s+=$5;r+=$7;h+=$8;t+=$3;if($10>m)m=$10}
                 END{print NR-1,n+0,s+0,r+0,h+0,m+0,t+0}' rounds.tsv)
        scope=opening
        if [[ -s ROUTES ]];then scope=interior;fi
        confirmed=
        if [[ -f VERIFIED ]];then
            # Reverify the archived parent book with both rule implementations.
            # No cache or SQLite connection is needed.
            a=$(zstd -qdc verified.tsv.zst |"$bin/check")
            b=$(zstd -qdc verified.tsv.zst |"$bin/bits")
            [[ $a == "$b" && -n $a ]]
            confirmed=$(
                { printf '%s\n' "$a";echo '#';tar -I zstd -xOf replay.tar.zst replay/confirmed.tsv; } |
                awk '/^#$/{phase=1;next}
                     !phase{s[$1]=$2;next}
                     NF!=2||seen[$1]++||!($1 in s)||$2!=s[$1]{exit 1}
                     {print "ok",$1,$2}')
        fi
        claims=$(wc -l <claims.tsv)
        if ((claims>0));then [[ -n $confirmed ]];fi
        delta=$(awk 'FILENAME==ARGV[1]{s[$1]=$2;next}$2&&!s[$1]{n++}END{print n+0}' initial.tsv replies.tsv)
        bytes=$(du -sb . |cut -f1)
        echo "begin $i $arm $mode $width $caps $policy $rounds $queries $solved $raised $shallow $maxnodes $us $scope $claims $bytes $delta"
        if [[ -n $confirmed ]];then printf '%s\n' "$confirmed";fi
        awk '{print "required",$1,$2}' claims.tsv
        if ((rounds));then
            tar -I zstd -xOf chunks.tar.zst |zstd -qdc|tar -ixOf - tasks.tsv gpu/rounds.tsv
        fi
        echo finish
    )
done |awk -v label="$worker" '
    BEGIN{
        OFS=","
        print "worker,slice,arm,status,mode,width,slots,policy,batches,queries,direct,internal,shallow,peak_nodes,round_us,confirmed,claims,bytes,repeat_path,repeat_board,unique_boards,expanded,service_ms,client_us,scope,first_parent,new_reply,fresh_boards"
    }
    /^partial |^absent /{print label,$2,$3,$1,"","","","","","","","","","","","","","","","","","","","","","","","";next}
    /^begin /{
        if(active||NF!=18)exit 1
        active=1
        i=$2;arm=$3;mode=$4;width=$5;slots=$6;policy=$7;rounds=$8;queries=$9;solved=$10
        raised=$11;shallow=$12;maxnodes=$13;us=$14;scope=$15;claims=$16;bytes=$17;delta=$18;confirmed=fresh=required=newBoards=0
        n=repeatPath=repeatBoard=unique=x=ms=client=v=initial=0
        next
    }
    /^ok /{
        if(!active||NF!=3||$3!~/^(-1|1)$/||(($2 in sign)&&sign[$2]!=$3))exit 1
        if(!($2 in sign))fresh++
        sign[$2]=$3;checked[$2]=i;confirmed++;next
    }
    /^required /{
        if(!active||NF!=3||checked[$2]!=i||sign[$2]!=$3)exit 1
        required++;next
    }
    /^finish$/{
        if(!active||required!=claims||n!=queries||v!=solved||initial!=queries)exit 1
        print label,i,arm,"sealed",mode,width,slots,policy,rounds,queries,solved,raised,shallow,maxnodes,us,confirmed,claims,bytes,repeatPath,repeatBoard,unique,sprintf("%.0f",x),ms,client,scope,fresh,delta,newBoards
        active=0;next
    }
    {
        if(!active)exit 1
        cols=split($0,t,"\t")
        if(cols==12&&t[1]=="round")next
        if(cols==12&&t[1]~/^[1-9][0-9]*$/){
            if(t[1]==1)initial+=t[4]
            x+=t[5];v+=t[6];ms+=t[10];client+=t[11]
            next
        }
        if((cols!=4&&cols!=5)||split(t[2],f," ")!=6)exit 1
        key=t[1];board=f[1]" "f[2]" "f[4]
        if((key in history)&&history[key]!=i)repeatPath++
        if((board in first)&&first[board]!=i)repeatBoard++
        if(!(board in last)||last[board]!=i)unique++
        if(!(key in history))history[key]=i;last[board]=i;if(!(board in first)){first[board]=i;newBoards++}
        n++
    }
    END{if(active)exit 1}
'
