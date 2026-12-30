#!/usr/bin/env bash
# Run from the repository root. Use a private TMPDIR on a worker.
set -euo pipefail
umask 077
export LC_ALL=C
d=$PWD/bench/deterministic/week/monitor
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -std=c++23 -O3 -I. "$d/monitor.cpp" -o "$tmp/monitor"
c++ -std=c++23 -O3 -I. bench/deterministic/check.cpp -o "$tmp/check"
cat > "$tmp/fixture.cpp" <<'CPP'
#define ANTICHESS_COMBINE_LIBRARY
#include "bench/deterministic/combine/combine.cpp"
using namespace std;
int main() {
    Store book;
    ifstream journal("trees/certificates.tsv");
    for(string key,json; getline(journal,key,'\t') && getline(journal,json);)
        retain(book,key,verify(key,json));
    ifstream seeds("seed");
    for(string key,fenText;getline(seeds,key,'\t') && getline(seeds,fenText);) {
        Replay r{{},{}};
        auto m=legal(follow(key,r).board);
        int gaps=0;
        for(int i=0;i<m.count;++i) {
            auto child=key+Replay::uci(m.items[i]);
            Replay replay{{},{}};
            auto p=follow(child,replay);
            auto degree=legal(p.board).count;
            cout<<child<<"\t";
            if(book.contains(child))
                cout<<"1\t-1\t"<<degree<<'\t'<<book.at(child).nodes
                    <<"\ttrees/certificates.tsv#"<<child<<'\t';
            else {cout<<"0\t"<<degree<<'\t'<<degree<<"\t0\t\t"; ++gaps;}
            cout<<fen(p.board,p.clock,p.fullmove)<<'\n';
        }
        cout<<key<<"\t0\t"<<gaps<<'\t'<<m.count<<"\t0\t\t"<<fenText<<'\n';
    }
    for(auto& [key,p]:book) if(key.size()==29) {
        Replay r{{},{}};
        auto start=follow(key,r);
        cout<<key<<'\t'<<(p.win?1:-1)<<"\t-1\t"<<legal(start.board).count
            <<'\t'<<p.nodes<<"\ttrees/certificates.tsv#"<<key<<'\t'
            <<fen(start.board,start.clock,start.fullmove)<<'\n';
    }
}
CPP
c++ -std=c++23 -O3 -I. "$tmp/fixture.cpp" -o "$tmp/fixture"
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz \
    bench/cluster/critical/leverage/round2/proofs.tsv.gz >"$tmp/public"
awk -F'\t' '$1!~/f2f3$/ {print "x"$0}' bench/c4root/d6.tsv >"$tmp/seeds"
cd "$tmp"
fail(){
    if "$@" >/dev/null 2>&1;then echo "unexpected success: $*" >&2;exit 1;fi
}
capture(){ bash "$d/capture.sh" ./monitor "lane$1" "out$1" >report; }
merge(){ bash "$d/merge.sh" ./monitor "$@"; }
for i in 0 1 2 3;do
    mkdir -p "lane$i"/{trees,waves/1/{scout,focus}}
    (
        cd "lane$i"
        awk -v n="$i" '(NR-1)%4==n' ../seeds >seed
        awk 'NR==FNR{s[$1]=1;next} substr($1,1,21) in s' seed ../public >trees/certificates.tsv
        ../fixture >wave
        gzip -c wave >waves/1/out.tsv.gz
        for stage in scout focus;do
            head -1 seed >"waves/1/$stage/job0000"
            awk '{print $1,0,0,0,0}' "waves/1/$stage/job0000" >"waves/1/$stage/job0000.score"
            touch "waves/1/$stage/ready"
        done
        cp waves/1/scout/job0000 waves/1/tasks
        cp seed all.tsv
        cp waves/1/focus/job0000 waves/1/deep
        touch waves/1/complete
    )
    capture "$i"
done
merge all out{0,1,2,3}/latest >summary
./check <all/proofs.tsv >verified
awk '$2!=1{bad=1}{n+=$3} END{exit bad || NR!=110 || n!=1070337}' verified
awk '{n+=$3;white+=$4;black+=$5;missing+=$6}
     END{exit NR!=10 || n!=219 || white!=110 || black || missing!=109}' summary
fail merge incomplete out{0,1,2}/latest
fail merge repeated out{0,1,2,3,3}/latest
# Genuine transposition after an en passant capture vs an ordinary one.
# Only the first history has an indexed strategy. Also supply one invalid
# joined strategy and an unrelated request with no evidence.
ep=xc2c4b7b5c4b5d7d6b2b4a7a5
other=xc2c4b7b5c4b5d7d6b2b4a7a6
mkdir -p alias/{trees,trees-joined}
awk -F'\t' -v k="$ep" '$1==k{
    sub(/^[^\[]*\[\{"move":"b5a6","proof":/,"",$2)
    print k"b5a6\t"substr($2,1,length($2)-3)}' public >alias/trees/certificates.tsv
echo "$ep"b5a6 | ./check --positions >alias/all.tsv
printf '{}\n' >"alias/trees-joined/$other"b5a6.json
printf '%s\n' "$other"b5a6 xc2c4b7b5c4b5d7d6g2g4 >requests
bash "$d/lookup.sh" ./monitor alias requests recovered
./check <recovered/proofs.tsv | awk -v k="$other"b5a6 'END{exit NR!=1 || $1!=k || $2!=-1}'
[[ $(wc -l <recovered/rejected.tsv) == 1 && $(wc -l <recovered/unknown) == 1 ]]
bash "$d/lookup.sh" ./monitor lane2 requests extracted
cmp recovered/proofs.tsv extracted/proofs.tsv
awk -v k="$other" 'END{exit NR!=1 || $2!=k || $4!=-1}' extracted/matches.tsv
# Remove a sixth-ply strategy. An independently replayed seventh-ply
# witness must still be enough for the monitor to derive its parent.
cp -r lane2 composed
(
    cd composed
    sed -i "/^$ep/d" trees/certificates.tsv
    cat ../alias/trees/certificates.tsv >>trees/certificates.tsv
    ../fixture | gzip -c >waves/1/out.tsv.gz
)
bash "$d/capture.sh" ./monitor composed joined >report
awk -v k="$ep" '$1==k && $2==1 && $4=="composed"{found=1} END{exit !found}' joined/latest/closures.tsv
./check <joined/latest/proofs.tsv >verified
# Verify incremental append and a durable closure notification. A partial
# journal tail must not poison the next offset.
cp -r lane3 trial
head -1 trial/trees/certificates.tsv >held
sed -i '1d' trial/trees/certificates.tsv
(cd trial; ../fixture | gzip -c >waves/1/out.tsv.gz)
head -c 10 held >>trial/trees/certificates.tsv
captureRun(){ bash "$d/capture.sh" ./monitor trial log >report; }
captureRun
grep -q $'^deferred_tail_bytes\t10$' report
tail -c +11 held >>trial/trees/certificates.tsv
cp -r lane3/waves/1 trial/waves/2
captureRun
[[ $(wc -l <log/latest/closures.tsv) == 1 ]]
[[ $(cut -f1 held) == "$(cut -f1 log/latest/closures.tsv)" ]]
captureRun
grep -qx unchanged report
cp -r trial/waves/2 trial/waves/3
: >trial/waves/3/focus/job0000.score
fail captureRun
cp trial/waves/{2,3}/focus/job0000.score
mv trial/all.tsv trial/saved
: >trial/all.tsv
fail captureRun
mv trial/saved trial/all.tsv
truncate -s -2 trial/waves/3/out.tsv.gz
fail captureRun
awk -F'\t' 'BEGIN{OFS=FS} $2>0&&!seen++{$2=-1} 1' trial/wave |gzip -c >trial/waves/3/out.tsv.gz
fail captureRun
cp trial/waves/{1,3}/out.tsv.gz
fail captureRun  # lost proof
cp trial/waves/{2,3}/out.tsv.gz
cut -f1 held | awk '{print $1"\t{}"}' >>trial/trees/certificates.tsv
fail captureRun
[[ $(readlink log/latest) == 2 ]]
echo damaged >>out0/latest/proofs.tsv
fail capture 0
echo 'OK: ten roots, 219 legal replies, 110 positive replays, 109 unknown. Incremental/recovery checks passed.'
