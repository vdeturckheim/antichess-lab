#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: test.sh TOOLS WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
tools=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
mapfile -t roots <"$here/roots"
zstd -dc "$here/donors.zst" >sources
timed(){ local name=$1; shift; /usr/bin/time -f "$name\t%e\t%M" -o "$name.time" "$@"; }
check(){
    local row=$1
    if [[ ! -s "$row" ]];then : >"$row.ok";return;fi
    for app in check bits;do
        timed "$row.$app" "$bin/$app" <"$row" >"$row.$app.tsv"
    done
    cmp "$row.check.tsv" "$row.bits.tsv"
    cp "$row.check.tsv" "$row.ok"
}
check sources
for n in 0 1;do
    from=${roots[n]};to=${roots[1-n]}
    target=ke3
    [[ $n = 0 ]]||target=qb3
    awk -v k="$from" 'index($1,k)==1' sources >donor.$n
    awk -v k="$from" 'length($1)==length(k)+4' donor.$n >direct.$n
    for pass in direct donor;do
        depth=0; [[ $pass != donor ]]||depth=4
        timed "$pass.$n" "$tools/borrow" "$from" "$to" "$depth" "$pass.$n.gaps" \
            <"$pass.$n" >"$pass.$n.new" 2>"$pass.$n.stats"
        check "$pass.$n.new"
    done
    timed "exact.$n" "$tools/meet" "donor.$n" "$here/$target.keys" 6 900000 \
        >"exact.$n.new" 2>"exact.$n.stats"
    check "exact.$n.new"
    awk -v to="$to" 'index($1,to)!=1||seen[$1]++ {exit 1}' "exact.$n.new"
done
cat exact.?.stats >meet.tsv
cat direct.?.stats donor.?.stats >transfer.tsv
cat direct.?.new.ok donor.?.new.ok exact.?.new.ok >verified.tsv
cat *.time >measured.tsv
for f in meet.tsv transfer.tsv verified.tsv;do
    cmp "$f" "$here/$f"
done
cat meet.tsv
