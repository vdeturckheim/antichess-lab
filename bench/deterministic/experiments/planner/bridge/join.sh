#!/usr/bin/env bash
# Join a Black strategy stream with the full-history sibling certificates.
# Usage: join.sh BIN ROOT DEEP_KEY DEEP.dag SIBLINGS.tsv NEW_DIRECTORY
set -euo pipefail
export LC_ALL=C
b=$(realpath "$1")
root=$2
key=$3
stream=$(realpath "$4")
trees=$(realpath "$5")
[[ $key == "$root"* && $stream == *.dag ]]
mkdir -- "$6"
cd "$6"
"$b/path" "$key" "$stream" >deep.check
"$b/check" <"$trees" >signed
"$b/path" "$key" --siblings >all
awk -F'\t' -v root="$root" 'index($1,root)==1{print $2}' all >needed
cp "$stream" tip.dag
awk -F'\t' -v root="$root" -v leaf="$key" '
    function emit(file,k,    n,m) {
        printf "%s",file
        k=substr(k,length(root)+1)
        while(k!=""){
            n=substr(k,5,1)~/[nbrqk]/ && substr(k,6,1)!~/[1-8]/ ? 5 : 4
            if(length(k)<n)exit 1
            printf " %s",substr(k,1,n)
            k=substr(k,n+1)
        }
        print ""
    }
    FILENAME==ARGV[1]{want[$1]=1;next}
    $1 in want{file=++n ".json";print $2 >file;close(file);emit(file,$1);delete want[$1]}
    END{for(k in want)print "missing "k >"/dev/stderr";if(length(want))exit 1;emit("tip.dag",leaf)}
' needed "$trees" >manifest
fen=$(echo "$root"|"$b/check" --positions|cut -f2)
"$b/join" "$fen" <manifest >proposed
"$b/path" "$root" proposed >replayed
mv proposed strategy.dag
cat replayed
