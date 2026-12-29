# Usage: awk -v first=221 -v last=271 -v worker=A -f notice-audit.awk lean.log
$1=="round"{round=$2;errors=0;seed=0;rows=0;checked=0;next}
$0=="incomplete row"{errors++}
$0=="using seed"{seed=1}
$2=="local"{rows=$1}
$2=="checked"{checked=$1}
$1=="status"&&round>=first&&round<=last{
    n++;failures+=($2!=0);fallback+=seed
    if(errors>0){
        count++;notices+=errors;bad+=rows;under+=rows<384;badproof+=checked
    }else{
        good+=rows;cleanunder+=rows<384;goodproof+=checked
    }
}
END{
    if(n!=last-first+1)exit 2
    print worker","n","notices+0","count+0","under+0","bad+0","badproof+0","cleanunder+0","good+0","goodproof+0","fallback+0","failures+0
}
