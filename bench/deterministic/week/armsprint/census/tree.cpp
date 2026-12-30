// Opening tree archive. Only the winner's choices need storage.
// Opponent replies are enumerated on the board in lexical UCI order.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <map>
using namespace std;
namespace {
void ensure(bool ok){
    if(!ok)throw runtime_error("invalid proof archive");
}
constexpr auto alphabet="0123456789abcdef";
size_t remaining;
void tick(unsigned depth){ensure(depth<=512 && remaining>0);--remaining;}
map<string,Move> actions(const Position& b){
    map<string,Move> list;
    for(auto pc:b.squares)if(pc&&color(pc)!=b.side){
        auto m=legal(b);
        for(int i=0;i<m.count;i++)
            ensure(list.emplace(Replay::uci(m.items[i]),m.items[i]).second);
        break;
    }
    return list;
}
string encode(Replay& r,const Position& b,bool win,unsigned depth){
    tick(depth);
    auto m=actions(b);
    r.expect(win?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)");
    map<string,string> children;
    string code;
    for(size_t i=0;i<(win?min<size_t>(1,m.size()):m.size());i++){
        if(i)r.expect(",");
        r.expect(R"({"move":")");
        auto end=r.json.find('"');
        string move(r.json.substr(0,end));
        ensure(m.contains(move)&&!children.contains(move));
        r.json.remove_prefix(end);
        r.expect(R"(","proof":)");
        if(win&&m.size()>1){
            auto rank=distance(m.begin(),m.find(move));
            ensure(rank<256);
            code+=alphabet[rank>>4];code+=alphabet[rank&15];
        }
        children.emplace(move,encode(r,play(b,m.at(move)),!win,depth+1));
        r.expect("}");
    }
    r.expect("]}");
    for(auto& [move,body]:children)code+=body;
    return code;
}
void decode(string_view& s,const Position& b,bool win,unsigned depth,string& out){
    tick(depth);
    auto m=actions(b);
    out+=win?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)";
    auto selected=m.begin();
    if(win&&m.size()>1){
        ensure(s.size()>=2);
        auto x=string_view(alphabet).find(s[0]),y=string_view(alphabet).find(s[1]);
        ensure(x<16&&y<16&&16*x+y<m.size());
        advance(selected,16*x+y);
        s.remove_prefix(2);
    }
    for(auto it=selected;it!=m.end();it++){
        if(it!=selected)out+=',';
        out+=R"({"move":")"+it->first+R"(","proof":)";
        decode(s,play(b,it->second),!win,depth+1,out);
        out+='}';
        if(win)break;
    }
    out+="]}";
}
void validate(const string& k,string_view json){
    Replay r{json,{}};
    auto p=follow(k,r);
    ensure(r.check(p.board,p.clock)&&r.json.empty());
}
}
int main(int argc,char** argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    if(argc!=2||(string(argv[1])!="encode"&&string(argv[1])!="decode"))
        throw runtime_error("usage: tree encode|decode <rows.tsv");
    string row;
    while(getline(cin,row)){
        auto tab=row.find('\t');
        ensure(tab!=string::npos);
        auto k=row.substr(0,tab);
        string_view src(row);src.remove_prefix(tab+1);
        Replay r{src,{}};
        auto b=follow(k,r).board;
        remaining=3000000;
        if(string(argv[1])=="encode"){
            validate(k,src);
            auto code=encode(r,b,true,0);
            ensure(r.json.empty());
            cout<<k<<'\t'<<code<<'\n';
        }else{
            string out;
            decode(src,b,true,0,out);
            ensure(src.empty());
            validate(k,out);
            cout<<k<<'\t'<<out<<'\n';
        }
    }
    ensure(cin.eof()&&bool(cout.flush()));
}catch(const exception&e){cerr<<e.what()<<'\n';return 1;}
