// Rebuild both move orders. Replay every transposed certificate with
// the destination's own prefix, never just the resulting board.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
using namespace std;
namespace {
const string prefix="xc2c4b7b5c4b5d7d6";
const string pawn=prefix+"b5b6", bishop=prefix+"g2g4c8g4b5b6";
const string a=pawn+"a7b6g2g4", c=pawn+"c7b6g2g4";
const string A=a+"c8g4", C=c+"c8g4", R=a+"a8a2", E=bishop+"g4e2";
const map<string,string> twins={{A,bishop+"a7b6"},{C,bishop+"c7b6"}};
const set<string> roots={A,C,R,E};
const string bishopFirst=A+"f2f3g4f3g1f3a8a2a1a2",rookFirst=A+"f2f3a8a2a1a2g4f3g1f3";
const set<string> focus={bishopFirst,C+"f2f3g4f3g1f3",C+"f1g2g4e2g2a8e2d1e1d1"};
using Keys=set<string>;
Store checked;
Keys extra;
map<string,Keys> children;
ofstream coverage("coverage.tsv"),gaps("holes.tsv"),replies("replies.tsv"),book("proofs.tsv"),dual("dual.tsv");
ofstream targets("targets.tsv"),pending("pending.tsv"),six("six.tsv"),conclusion("resolved.tsv");
void require(bool valid,const string& why) {
    if(!valid) throw runtime_error(why);
}
string position(const string& key) {
    Replay r{{},{}};
    auto p=follow(key,r);
    return fen(p.board,p.clock,p.fullmove);
}
const Keys& moves(const string& key) {
    auto [it,fresh]=children.try_emplace(key);
    if(fresh) {
        Replay r{{},{}};
        auto p=follow(key,r);
        bool enemy=false;
        for(auto pc:p.board.squares) if(pc && color(pc)!=p.board.side) enemy=true;
        if(enemy) {
            auto m=legal(p.board);
            for(int j=0;j<m.count;++j)it->second.insert(key+Replay::uci(m.items[j]));
        }
    }
    return it->second;
}
void routes() {
    require(moves(pawn)==Keys{pawn+"a7b6",pawn+"c7b6"},"unexpected 3.b6 captures");
    require(moves(prefix+"g2g4")==Keys{prefix+"g2g4c8g4"},"expected forced Bxg4");
    require(moves(a)==Keys{A,R} && moves(c)==Keys{C},"unexpected fourth move after b6");
    require(moves(bishop)==Keys{E,twins.at(A),twins.at(C)},"unexpected fourth move after g4");
    for(auto& [root,twin]:twins)
        require(position(root)==position(twin) && moves(root).size()==21,"bad transposition");
    require(position(bishopFirst)==position(rookFirst),"bad rook and bishop transposition");
    require(moves(A+"f2f3")==Keys{A+"f2f3g4f3",A+"f2f3a8a2"},"missing 5... capture");
    require(moves(A+"f2f3g4f3g1f3")==Keys{A+"f2f3g4f3g1f3a8a2"},"missing rook capture");
    require(moves(A+"f2f3a8a2a1a2")==Keys{A+"f2f3a8a2a1a2g4f3"},"missing bishop capture");
    require(moves(C+"f2f3")==Keys{C+"f2f3g4f3"},"missing 5...Bxf3");
}
int value(const string& key) {
    auto it=checked.find(key);
    return it==checked.end()?0:(it->second.win?1:-1);
}
void includePath(string key) {
    while(key.size()>=49) {
        extra.insert(key);
        size_t width=(key.back()>='1' && key.back()<='8')?4:5;
        key.resize(key.size()-width);
    }
}
void solve(const string& key) {
    if(value(key) || (key.size()>=49 && !extra.contains(key)))return;
    for(auto& child:moves(key))solve(child);
    if(auto proof=compose(key,checked))retain(checked,key,move(*proof));
}
void exportCut(const string& key) {
    auto& p=checked.at(key);
    if(!key.starts_with(rookFirst))book<<key<<'\t'<<p.json<<'\n';
    dual<<key<<'\t'<<p.json<<'\n';
    for(auto& [root,twin]:twins) if(key.starts_with(root)) {
        string alias=twin+key.substr(root.size());
        auto q=verify(alias,p.json);
        require(q.win==p.win && q.nodes==p.nodes,"unsafe transposition");
        dual<<alias<<'\t'<<q.json<<'\n';
    }
}
// Stop below each complete strategy. Descendants of an already proved
// node are redundant for reconstructing the current opening cut.
void describe(const string& key) {
    if(value(key)) {
        exportCut(key);
        if(key.size()==33)
            coverage<<key<<'\t'<<value(key)<<"\t-\t-\t-\n";
        return;
    }
    if(key.size()>=49 && !extra.contains(key))return;
    auto& next=moves(key);
    size_t unknown=0;
    for(auto& child:next) {
        if(!value(child))++unknown;
        else require(value(child)==1,"unpropagated winning witness");
    }
    require(unknown,"unpropagated complete set");
    if(key.size()==33)coverage<<key<<"\t0\t"<<next.size()<<'\t'<<next.size()-unknown<<'\t'<<unknown<<'\n';
    if(key.size()==37)gaps<<key<<'\t'<<next.size()<<'\t'<<unknown<<'\n';
    if(key.size()==41)replies<<key<<'\t'<<next.size()<<'\t'<<unknown<<'\n';
    for(auto& child:next)describe(child);
}
}
int main() try {
    routes();
    string row;
    while(getline(cin,row)) {
        auto tab=row.find('\t');
        require(tab!=row.npos && tab>=33 && tab<=69,"bad cut row");
        string key=row.substr(0,tab);
        require(roots.contains(key.substr(0,33)),"unexpected cut history");
        if(key.starts_with(rookFirst))key=bishopFirst+key.substr(rookFirst.size());
        // White can promote on ply 11 in the Bxe2 branch.
        if(key.size()>50) {
            bool supported=false;
            for(auto& target:focus)if(key.starts_with(target))supported=true;
            require(supported,"unexpected deep history");
            includePath(key.substr(0,key.size()-((key.back()>='1' && key.back()<='8')?4:5)));
        }
        retain(checked,key,verify(key,row.substr(tab+1)));
    }
    require(cin.eof() && !cin.bad(),"cut input");
    for(auto& target:focus)includePath(target);
    // The two 5.f3 captures exchange the order of forced replies.
    // Mirror all evidence and replay each destination before composing.
    includePath(rookFirst);
    for(auto& [key,p]:checked)if(key.starts_with(bishopFirst)) {
        auto alias=rookFirst+key.substr(bishopFirst.size());
        if(alias.size()>rookFirst.size())includePath(alias.substr(0,alias.size()-4));
        retain(checked,alias,verify(alias,p.json));
    }
    for(auto& key:roots) {
        solve(key);
        describe(key);
        if(twins.contains(key) && value(key))
            retain(checked,twins.at(key),verify(twins.at(key),checked.at(key).json));
    }
    for(auto& k:focus) {
        if(value(k)) {targets<<k<<'\t'<<value(k)<<"\t-\t-\n";continue;}
        size_t open=0;
        for(auto& child:moves(k))if(!value(child)) {
            ++open;
            pending<<child<<'\t'<<position(child)<<'\n';
            if(k==bishopFirst || k==C+"f2f3g4f3g1f3")
                six<<child<<'\t'<<position(child)<<'\n';
        }
        targets<<k<<"\t0\t"<<moves(k).size()<<'\t'<<open<<'\n';
    }
    for(auto& k:{a,c,bishop,pawn+"a7b6",pawn+"c7b6",prefix+"g2g4c8g4",pawn,prefix+"g2g4",prefix}) {
        if(auto p=compose(k,checked))retain(checked,k,move(*p));
    }
    if(value(prefix)==1)conclusion<<prefix<<'\t'<<checked.at(prefix).json<<'\n';
    require(coverage.flush() && gaps.flush() && replies.flush() && book.flush() && dual.flush() &&
            targets.flush() && pending.flush() && six.flush() && conclusion.flush(),"cut output");
    return 0;
} catch(const exception& e) {cerr<<e.what()<<'\n';return 1;}
