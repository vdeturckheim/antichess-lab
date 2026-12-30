// Extend the array-based DAG checker to full opening histories.
#define CERT_WIDE
#define CERT_LIBRARY
#include "../../../hard-search/check-dag.cpp"
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include <filesystem>
using namespace std;
static string decimal(__uint128_t n) {
    string s;
    do {s=char('0'+n%10)+s;n/=10;}while(n);
    return s;
}
int main(int argc,char** argv)try{
    if(argc!=2)throw runtime_error("verify DIR < manifest");
    unordered_set<string> seen;
    string line;unsigned i=0;
    while(getline(cin,line)){
        string k;int available=-1;
        istringstream in(line);in>>k>>available;
        ++i;
        cert::check(in && seen.insert(k).second && (available==0 || available==1),"invalid manifest");
        Replay history{{},{}};
        auto pos=follow(k,history);
        auto f=filesystem::path(argv[1])/(to_string(i)+".dag");
        if(!available){cert::check(!filesystem::exists(f),"unexpected stream");continue;}
        ifstream moves(f);
        cert::check(bool(moves),"missing moves");
        cert::Replay r{moves};
        auto result=r.verify(pos.board,pos.clock);
        cert::check(history.path.size()+result.height<=512,"full path too long");
        for(const auto &p:history.path){
            auto q=p;
            for(int ep=-1;ep<64;++ep){
                q.ep=ep;
                cert::check(!r.states.contains(cert::identity(q)),"repeated prefix board");
            }
        }
        cout<<k<<'\t'<<(pos.board.side?1:-1)<<'\t'<<decimal(result.size)<<'\t'
            <<r.states.size()<<'\t'<<r.choices<<'\t'<<result.height<<'\n';
    }
    cert::check(cin.eof()&&i&&cout.flush(),"stream failure");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
