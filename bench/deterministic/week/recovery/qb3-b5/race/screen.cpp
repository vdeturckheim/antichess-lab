// Search selected Black-to-move histories in one process. Priorities
// change which children receive a budget, never the replayed outcome.
#define SPLIT_LIBRARY
#include "../../../shortcut/split.cpp"
#include <algorithm>
#include <set>
#include <tuple>

namespace {
using namespace std;
struct Task {
    string history;
    U pn=1, dn=1;
};
struct Option {
    string history;
    vector<Task> todo;
};
bool hardFirst(const Task& a,const Task& b){
    uint64_t x=uint64_t(a.pn)*b.dn,y=uint64_t(b.pn)*a.dn;
    return x!=y?x>y:a.history<b.history;
}
bool tryWin(Task& t, U cap, U bits){
    Replay h{{},{}};
    auto start=follow(t.history,h);
    if(!start.board.side)throw runtime_error("expected Black to move");
    auto before=chrono::steady_clock::now();
    Compact search(cap,bits,6,0);
    search.target=1;search.cutoff=90;search.profile=14;search.filterBishops=true;
    search.visit(1,Board(start.board),infinity,infinity,0);
    auto& top=search.tree[1];
    t.pn=top.pn;t.dn=top.dn;
    bool kept=false;
    if(!top.pn&&!top.excluded()){
        ostringstream deferred;
        Split cut{search,deferred,0};
        cut.walk(1,t.history,start.board,0);
        kept=cut.kept==1&&!cut.pending;
    }
    cerr<<t.history<<','<<search.expanded<<','<<search.used<<','<<kept<<','<<!kept<<','
        <<chrono::duration<double>(chrono::steady_clock::now()-before).count()<<','
        <<cap<<','<<t.pn<<','<<t.dn<<'\n';
    return kept;
}
bool allowed(const string& key){
    Replay h{{},{}};
    try {(void)follow(key,h);return true;}
    catch(const runtime_error& e){
        string msg=e.what();
        if(msg=="prefix repetition"||msg=="prefix draw risk"||msg=="prefix too deep")return false;
        throw;
    }
}
void screen(const string& parent, U small, U big, ofstream& graph){
    Replay h{{},{}};
    auto pos=follow(parent,h);
    if(!pos.board.side)throw runtime_error("expected Black parent");
    auto legalBlack=legal(pos.board);
    vector<Option> options;
    for(int i=0;i<legalBlack.count;++i){
        auto m=legalBlack.items[i];
        Option o{parent+Replay::uci(m),{}};
        if(!allowed(o.history))continue;
        auto white=play(pos.board,m);
        auto moves=legal(white);
        bool safe=true;
        if(!moves.count)continue;
        for(int j=0;j<moves.count;++j){
            string child=o.history+Replay::uci(moves.items[j]);
            if(!allowed(child)){safe=false;break;}
            o.todo.push_back({child});
        }
        if(safe)options.push_back(move(o));
    }
    sort(options.begin(),options.end(),[](const auto& a,const auto& b){
        return pair(a.todo.size(),a.history)<pair(b.todo.size(),b.history);
    });
    for(auto& o:options){
        vector<Task> unresolved;
        for(auto& t:o.todo){
            graph<<t.history<<'\n';
            if(!tryWin(t,small,16))unresolved.push_back(t);
        }
        o.todo=move(unresolved);
        if(o.todo.empty())return;
        sort(o.todo.begin(),o.todo.end(),hardFirst);
    }
    stable_sort(options.begin(),options.end(),[](const auto& a,const auto& b){
        return a.todo.size()<b.todo.size();
    });
    for(auto& o:options){
        bool complete=true;
        for(auto& t:o.todo)if(!tryWin(t,big,21)){complete=false;break;}
        if(complete)return;
    }
}
}
int main(int argc,char** argv)try{
    if(argc!=4)throw runtime_error("usage: screen SMALL BIG GRAPH < PARENTS > PROOFS");
    auto small=stoul(argv[1]),big=stoul(argv[2]);
    if(!small||small>big||big>80000000)throw runtime_error("bad limits");
    ofstream graph(argv[3]);
    set<string> seen;
    string key;
    while(cin>>key){
        if(!seen.insert(key).second)throw runtime_error("duplicate parent");
        screen(key,small,big,graph);
    }
    graph.close();
    if(!graph||!cout.flush()||!cin.eof()||seen.empty())throw runtime_error("I/O failure or empty batch");
}catch(const exception& e){
    cerr<<e.what()<<'\n';
    return 1;
}
