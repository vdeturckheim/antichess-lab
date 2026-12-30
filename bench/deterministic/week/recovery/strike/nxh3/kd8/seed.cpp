// Convert a Black-oriented bounded DFPN failure into tentative White
// choices. The file contains histories only. No score is a proof.
#define SPLIT_LIBRARY
#include "shared.cpp"
using namespace std;
namespace {
size_t visits=0,rows=0;
void emit(Compact& search,U i,const string& key,unsigned depth){
    if(depth>512||++visits>1000000)throw runtime_error("seed graph limit");
    if(search.tree[i].pending==Compact::ref)i=search.tree[i].first;
    const Slot& n=search.tree[i];
    if(!n.solved())throw runtime_error("unresolved branch");
    if(!n.first){
        cout<<key<<'\n';++rows;return;
    }
    bool used=false;
    for(U j=n.first;j;j=search.tree[j].next){
        const Slot& c=search.tree[j];
        if(!n.pn&&c.dn)continue;
        used=true;
        emit(search,j,key+uci(c.get()),depth+1);
        if(!n.pn)break;
    }
    if(!used)throw runtime_error("missing choice");
}
}
int main(int argc,char** argv)try{
    if(argc!=2)throw runtime_error("usage: seed KEY");
    string key=argv[1];
    Replay r{{},{}};
    auto root=follow(key,r);
    Compact s(28800000,21,4,0);
    s.cutoff=90;s.profile=13;s.target=1;s.filterBishops=true;
    s.visit(1,Board(root.board),infinity,infinity,0);
    cerr<<"expanded "<<s.expanded<<" slots "<<s.used<<"\n";
    if(s.tree[1].dn||!s.tree[1].excluded())
        throw runtime_error("expected excluded defense");
    emit(s,1,key,0);
    cerr<<"nodes "<<visits<<" seeds "<<rows<<"\n";
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
