#!/usr/bin/env bash
# Run inside a private cache directory after a completed round.
set -euo pipefail
export LC_ALL=C
rank=$1
awk -F'\t' -v rank="$rank" '
    NF!=4 || ($2!=1 && $2!=-1) {exit 1}
    $1 in sign && (sign[$1]!=$2||fen[$1]!=$3){exit 1}
    {sign[$1]=$2;fen[$1]=$3;if(FILENAME=="hits" rank)local[$1]=1
     if(!($1 in tree)||length(tree[$1])>length($4))tree[$1]=$4}
    END{for(k in tree)print k"\t"sign[k]"\t"fen[k]"\t"tree[k]"\t"(k in local)}' hits{0,1,2,3} >best
# Resolve aliases to registered keys by exact FEN. Keep missing children private.
awk -F'\t' '
    FILENAME=="best"{if(!($3 in trees)||length(trees[$3])>length($4)){
        keys[$3]=$1;trees[$3]=$4
    }
    if($5)local[$3]=1
    next}
    $7 in trees {
        if(!$2 && !($7 in used)){
            print $1"\t"trees[$7] >"direct"
            if(!local[$7])remote++
        }
        used[$7]=1
    }
    END{for(f in trees)if(!(f in used)){
        print keys[f]"\t"f >"extra"
        print keys[f]"\t"trees[f] >"missing"
        if(!local[f])more++
    }
    print remote+0,more+0}' best baseline/status.tsv >remote
touch direct extra missing
mkdir rebuilt
cp baseline/lift.memo rebuilt/
cat direct missing >>private/certificates.tsv
cat all.tsv extra | OMP_NUM_THREADS=2 nice -n 10 ../lift.base private rebuilt ../seed 2>rebuild.log
cat rebuild.log
wc -l best direct missing
cat remote
awk -F'\t' 'FILENAME==ARGV[1]{a[$1]=1;next} $1 in a{print $1,$2,$3}' ../seed rebuilt/status.tsv
