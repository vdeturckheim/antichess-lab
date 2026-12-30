// Reject a replay if any prefix is unsafe for the shared move stream.
#define CERT_WIDE
#define CERT_LIBRARY
#ifdef TRANSPOSITION_WHITE
#include "white.inc"
constexpr int owner=0;
#else
#include "bench/hard-search/check-dag.cpp"
constexpr int owner=1;
#endif
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
using namespace std;
static string decimal(__uint128_t n) {
    string s;
    do {s=char('0'+n%10)+s;n/=10;}while(n);
    return s;
}
int main(int argc,char** argv) try {
    cert::check(argc==2,"usage: array STRATEGY.dag < keys");
    vector<string> keys;
    unordered_set<string> seen;
    vector<anti::Position> prior;
    size_t longest=0;
    int quiet=0;
    Start root;
    for(string k;getline(cin,k);){
        cert::check(seen.insert(k).second,"duplicate key");
        Replay history{{},{}};
        auto pos=follow(k,history);
        if(keys.empty())root=pos;
        cert::check(cert::identity(pos.board)==cert::identity(root.board),"different boards");
        quiet=max(quiet,pos.clock);
        longest=max(longest,history.path.size());
        prior.insert(prior.end(),history.path.begin(),history.path.end());
        keys.push_back(k);
    }
    cert::check(cin.eof()&&!cin.bad()&&!keys.empty(),"invalid keys");
    ifstream moves(argv[1]);
    cert::check(bool(moves),"missing stream");
    cert::Replay proof{moves};
    auto result=proof.verify(root.board,quiet);
    cert::check(longest+result.height<=512,"path length");
    for(auto board:prior){
        for(int ep=-1;ep<64;++ep){
            board.ep=ep;
            cert::check(!proof.states.contains(cert::identity(board)),"repeated prefix");
        }
    }
    for(auto& k:keys)
        cout<<k<<'\t'<<(root.board.side==owner?1:-1)<<'\t'<<decimal(result.size)
            <<'\t'<<proof.states.size()<<'\t'<<proof.choices<<'\t'<<result.height<<'\n';
    cert::check(bool(cout.flush()),"output failure");
} catch(const exception& e) {
    cerr<<e.what()<<'\n';return 1;
}
