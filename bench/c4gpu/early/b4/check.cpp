// Check a conditional strategy, including the full approach to each leaf.
#define main old_replay_main
#include "tests/replay.cpp"
#undef main
#define main old_expand_main
#include "bench/frontier/expand.cpp"
#undef main
#include <map>
#include <set>
using namespace std;

map<string,string> load(const string& name) {
    ifstream file(name);
    string id, value;
    map<string,string> result;
    while (getline(file,id,'\t') && getline(file,value))
        if (!result.emplace(id,value).second) throw runtime_error("duplicate key");
    if (!file.eof() || result.empty()) throw runtime_error("bad file " + name);
    return result;
}
bool viaH3=false;
const map<string,string> alt{
    {"xb5b4","h2h3"}, {"xh7h2","h1h2"},
    {"xb5b4h2h3b4d2","e1d2"}, {"xb5b4h2h3h7h3","h1h3"},
    {"xb5b4h2h3b4d2e1d2h7h3","h1h3"}, {"xb5b4h2h3h7h3h1h3b4d2","e1d2"},
    {"xh7h2h1h2b5b4","h2h3"}, {"xh7h2h1h2b5b4h2h3b4d2","e1d2"}
};
const string hub="xb5b4h2h3b4d2e1d2h7h3h1h3";
map<string,string> expected;
const map<string,string> policy{
    {"xb5b4","c1b2"}, {"xh7h2","h1h2"},
    {"xb5b4c1b2b4b2","a1c1"}, {"xb5b4c1b2h7h2","h1h2"},
    {"xh7h2h1h2b5b4","c1b2"}
};
map<string,string> proofs, gaps, leaf;
set<string> visited;
vector<Position> path;

void walk(Position p,int clock,string id,string_view opening) {
    auto l = legal(p);
    if (!l.count || clock >= 99) throw runtime_error("terminal internal position");
    for (auto& a : path)
        if (a.side == p.side && equal(a.squares,a.squares+64,p.squares))
            throw runtime_error("cycle");
    auto board = fen(p,clock,1+path.size()/2);
    if (opening.empty()) {
        if (id=="x" && load("root.tsv").at("x") != board) throw runtime_error("root FEN");
        // Only coalesce after the last capture resets the halfmove clock.
        auto canonical = id;
        if (id.starts_with("xb5b4c1b2h7h2h1h2") && id.size()==21)
            canonical = "xh7h2h1h2b5b4c1b2" + id.substr(17);
        if (viaH3 && id.size()>=25) {
            canonical=hub+id.substr(25);
            if (expected.at(canonical)!=board) throw runtime_error("incorrect h3 transposition");
        }
        if (gaps.contains(canonical) || proofs.contains(canonical)) {
            if (p.side) throw runtime_error("expected White");
            auto [it, fresh] = leaf.emplace(canonical,board);
            if (!fresh && it->second != board) throw runtime_error("bad transposition");
            visited.insert(id);
            if (gaps.contains(canonical)) {
                if (gaps.at(canonical) != board) throw runtime_error("bad gap");
                cout << id << " unknown\n";
            } else {
                ifstream file(canonical+".json");
                string s;
                if (!getline(file,s) || file.peek()!=EOF) throw runtime_error("bad proof");
                Replay r{s,path};
                if (!r.check(p,clock) || !r.json.empty() || to_string(r.nodes)!=proofs.at(canonical))
                    throw runtime_error("invalid White win");
                cout << id << " win " << r.nodes << "\n";
            }
            return;
        }
    }
    string choice = opening.empty() ? (p.side ? "" : (viaH3?alt:policy).at(id)) : string(opening.substr(0,4));
    path.push_back(p);
    int branches=0;
    for (int j=0;j<l.count;++j) {
        auto m=l.items[j];
        auto u=Replay::uci(m);
        if (!choice.empty() && choice!=u) continue;
        int q=kind(p.squares[m.from])==Pawn || p.squares[m.to] ? 0 : clock+1;
        walk(play(p,m),q,opening.empty()? id+u : id,
             opening.empty()? opening : opening.substr(4));
        ++branches;
    }
    path.pop_back();
    if (!branches) throw runtime_error("illegal selection " + choice);
}
int main(int argc, char**) try {
    proofs=load("proofs.tsv");
    gaps=load("gaps.tsv");
    if (argc>1) {
        viaH3=true;
        gaps.clear();
        for(auto it=proofs.begin();it!=proofs.end();)
            if(it->first.size()>13 || it->first=="xb5b4c1b2b4d2") it=proofs.erase(it);
            else ++it;
        expected=load("seed");
        for (auto& [id,record]: load("coverage.tsv")) {
            istringstream row(record);
            int sign, count;
            string board;
            if(!(row>>sign>>count) || row.get()!='\t' || !getline(row,board)) throw runtime_error("bad h3 row");
            expected[id]=board;
            if(sign==0 && !count) gaps[id]=board;
            else if(sign==1 && count>0) proofs[id]=to_string(count);
            else throw runtime_error("h3 outcome");
        }
    }
    walk(parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"),0,"x",
         "c2c4b7b5c4b5e7e6b1c3d7d5c3d5d8d5d1c2d5b5c2h7h8h7b2b4");
    if(viaH3){
        if (leaf.size()!=30 || visited.size()!=82 || proofs.size()+gaps.size()!=30)
            throw runtime_error("h3 coverage mismatch");
        cout << "h3 strategy, " << proofs.size() << " distinct White wins and " << gaps.size() << " distinct gaps.\n";
        return 0;
    }
    if (leaf.size()!=11 || proofs.size()!=9 || gaps.size()!=2 || visited.size()!=13)
        throw runtime_error("coverage mismatch");
    for (auto& [id,_] : leaf)
        if (!visited.contains(id)) throw runtime_error("missing canonical path");
    cout << "13 paths, 9 distinct White wins and 2 distinct gaps. Root unproved here.\n";
} catch (const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
