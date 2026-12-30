// Reconstruct what one dispatch proves by itself. No book, table or search
// score is consulted. A key identifies the complete opening history.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../../combine/combine.cpp"
using namespace std;

namespace {
string up(string key) {
    size_t n = key.back() >= '1' && key.back() <= '8' ? 4 : 5;
    if (key.size() <= n) throw runtime_error("bad path");
    key.resize(key.size()-n);
    return key;
}
bool targetWon(const string &key, const Proof &p, bool black) {
    Replay r{{},{}};
    return (bool(follow(key,r).board.side) == black) == p.win;
}
}

int main(int argc, char **argv) try {
    if (argc != 5) throw runtime_error("fold ROOT black|white GAPS PARENTS <proofs");
    const string root=argv[1], side=argv[2];
    if (side!="white" && side!="black") throw runtime_error("invalid target");
    const bool black=side=="black";
    Replay r{{},{}};
    (void)follow(root,r);
    ifstream gaps(argv[3]);
    ofstream parents(argv[4]);
    if (!gaps || !parents) throw runtime_error("failed to open paths");
    Store store;
    set<string> above, wanted, cut;
    string line;
    while (getline(gaps,line)) {
        if (!line.starts_with(root) || !cut.insert(line).second)
            throw runtime_error("invalid or duplicate gap");
        Replay history{{},{}};
        (void)follow(line,history);
    }
    if (!gaps.eof() || gaps.bad()) throw runtime_error("gap read failure");
    while (getline(cin,line)) {
        auto sep=line.find('\t');
        auto key=line.substr(0,sep);
        if (sep==string::npos || !key.starts_with(root) || store.contains(key))
            throw runtime_error("invalid or duplicate record");
        auto p=verify(key,line.substr(sep+1));
        if (targetWon(key,p,black)) wanted.insert(key);
        retain(store,key,move(p));
        while (key!=root) {
            key=up(key);
            if (key.size()<root.size()) throw runtime_error("outside root");
            if (!above.insert(key).second) break;
        }
    }
    if (!cin.eof() || cin.bad()) throw runtime_error("proof read failure");
    const auto verified=store.size(), desired=wanted.size();
    for (auto it=above.rbegin(); it!=above.rend(); ++it) {
        const auto &key=*it;
        if (store.contains(key)) continue;
        // The composer enumerates all legal moves. It can emit a win
        // with one losing child, a loss only with complete coverage.
        if (auto p=compose(key,store)) {
            if (targetWon(key,*p,black)) wanted.insert(key);
            parents<<key<<'\t'<<p->json<<'\n';
            retain(store,key,move(*p));
        }
    }
    parents.close();
    if (!parents) throw runtime_error("parent write failure");
    unsigned covered=0;
    for (auto k:cut) {
        for (;;) {
            if (wanted.contains(k)) {++covered;break;}
            if (k==root) break;
            k=up(k);
        }
    }
    cout<<verified<<'\t'<<desired<<'\t'<<store.size()-verified<<'\t'
        <<wanted.size()-desired<<'\t'<<covered<<'\t'<<int(store.contains(root))<<'\n';
} catch (const exception &e) { cerr<<e.what()<<'\n'; return 1; }
