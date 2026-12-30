// Assemble the Ba6 safety strategy. The independent verifiers only need
// the final byte stream, never the sources used to suggest its moves.
#define REPLAY_SUBTREE
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <unordered_map>
using namespace anti;
using namespace std;
namespace {
void need(bool ok){if(!ok)throw runtime_error("invalid partial strategy");}
string identityOf(const Position& p){
    static_assert(sizeof(p)==66);
    return string(reinterpret_cast<const char*>(&p),sizeof p);
}
unordered_map<string,string> choices;
Position board(const string& key){
    Replay r{{},{}};
    return follow(key,r).board;
}
void keep(const Position& p,string_view json,bool){
    const string_view before="\"move\":\"";
    if(p.side||json.find(before)==string_view::npos)return;
    json.remove_prefix(json.find(before)+before.size());
    choices.try_emplace(identityOf(p),json.substr(0,json.find('"')));
}
void traverse(const string& history,istream* source){
    vector<Position> queue;
    unordered_set<string> reached;
    auto add=[&](Position p){
        if(reached.insert(identityOf(p)).second)queue.push_back(p);
    };
    add(board(history));
    for(size_t i=0;i<queue.size();++i){
        Position p=queue[i];
        auto m=legal(p);
        bool w=false,b=false;
        for(auto x:p.squares)if(x)(color(x)?b:w)=true;
        need(b);
        if(!w||!m.count){need(!w||!p.side);continue;}
        sort(m.items,m.items+m.count,[](Move x,Move y){
            return Replay::uci(x)<Replay::uci(y);
        });
        if(p.side){
            for(int j=0;j<m.count;++j)add(play(p,m.items[j]));
        }else{
            int j=0;
            if(source){
                j=source->get();
                need(j>=0&&j<m.count);
                choices.try_emplace(identityOf(p),Replay::uci(m.items[j]));
            }else{
                auto expected=choices.at(identityOf(p));
                while(j<m.count&&Replay::uci(m.items[j])!=expected)++j;
                need(j<m.count&&j<256);
                cout.put(char(j));
            }
            add(play(p,m.items[j]));
        }
    }
    if(source)need(source->peek()==EOF&&!source->bad());
}
}
int main(int argc,char** argv)try{
    need(argc==5);
    string root=argv[1],line;
    while(getline(cin,line)){
        auto tab=line.find('\t');
        need(tab!=string::npos);
        Replay r{string_view(line).substr(tab+1),{}};
        auto s=follow(line.substr(0,tab),r);
        r.visitSubtree=keep;
        need(!s.board.side&&r.check(s.board,s.clock)&&r.json.empty());
    }
    need(cin.eof());
    string a=root+"d2d4a6e2";
    string b=a+"f1e2";
    choices[identityOf(board(root))]="d2d4";
    choices[identityOf(board(a))]="f1e2";
    choices[identityOf(board(b+"d6c5"))]="d4c5";
    choices[identityOf(board(b+"d6c5d4c5e6e5"))]="f4e5";
    choices[identityOf(board(b+"e6e5"))]="f4e5";
    ifstream king(argv[2],ios::binary),pawn(argv[3],ios::binary);
    traverse(b+"d6c5d4c5e6e5f4e5",&king);
    traverse(b+"e6e5f4e5d6e5",&pawn);
    string base=root.substr(0,141);
    need(root==base+"h8h3g1h3e7d6f3f4c8a6");
    string kingFirst=base+"e7d6";
    string rookFirst=base+"h8h3g1h3e7d6";
    choices[identityOf(board(kingFirst))]="f3f4";
    choices[identityOf(board(kingFirst+"f3f4h8h3"))]="g1h3";
    choices[identityOf(board(rookFirst))]="f3f4";
    string origin=argv[4];
    need(origin==kingFirst||origin==rookFirst||origin==root);
    traverse(origin,nullptr);
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
