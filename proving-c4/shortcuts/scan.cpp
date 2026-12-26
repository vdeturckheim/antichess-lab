// Include the certificate reader without depending on the search engine.
#define E4_LIBRARY
#include "../e4win/replay.cpp"
#include <map>
using namespace cert;
using namespace std;
struct Hit {string path,reply;int height;};
map<string,pair<string,int>> pool;
map<string,Hit> hits;
unordered_map<string,int> seen;
long long visits=0;
void walk(Position p, int left, string path, bool reset){
 ++visits;
 auto id=cert::identity(p);
 if(reset && pool.count(id)){
    auto [r,h]=pool.at(id);
    auto it=hits.find(id);
    if(it==hits.end()||it->second.path.size()>path.size()) hits[id]={path,r,h};
    return;
 }
 if(!left) return;
 auto [it,added]=seen.emplace(id,left);
 if(!added && it->second>=left)return;
 it->second=left;
 auto l=legal(p);
 for(int j=0;j<l.count;j++){
    auto m=l.items[j]; walk(play(p,m),left-1,path+" "+code(m),zero(p,m));
 }
}
int main(int argc,char**argv){
 check(argc==2,"depth required");
 target=0; requireWin=partial=true;
 auto parent=parse("4kb1r/3nnppp/P3p3/8/1P6/8/R2KPPPP/2B2BNR b - - 0 11");
 auto p=parse("4kb1r/3nnp1p/P3p3/6p1/1P2P3/8/R2K1PPP/2B2BNR b - - 0 12");
 prefix=cert::identity(p);
 pool.emplace(cert::identity(p), make_pair("root",0));
 auto follow=[](Position q, string text){
   istringstream line(text);bool fresh=false;
   for(string move;line>>move;){auto l=legal(q);int k=0;
     while(k<l.count && code(l.items[k])!=move)++k;
     check(k<l.count,"illegal shortcut");fresh=zero(q,l.items[k]);q=play(q,l.items[k]);}
   check(fresh,"clock not reset");return q;
 };
 auto direct=follow(parent,"g7g5 e2e4");
 auto delay=follow(parent,"g7g6 e2e3 g6g5 e3e4");
 check(direct.ep==20 && !direct.squares[27] && !direct.squares[29],"EP capture possible");
 direct.ep=-1;
 check(cert::identity(direct)==prefix && cert::identity(delay)==prefix,"different roots");
 auto a=legal(p);
 check(a.count==21,"bad donor");
 for(int j=0;j<a.count;j++){
    auto m=a.items[j];string name=code(m);
    ifstream file("streams/"+name+"-white.cut");
    check(bool(file),"missing stream");
    Replay r{file};r.verify(play(p,m),zero(p,m)?0:1);
    for(auto &[id,v]:r.states)if(v.height>0)pool.emplace(id,make_pair(name,v.height));
 }
 auto b=legal(parent);
 for(int i=0;i<b.count;i++){
   auto m=b.items[i];string root=code(m);
   if(root!="g7g6"&&root!="f7f5"&&root!="e8d8")continue;
   seen.clear();hits.clear();visits=0;
   walk(play(parent,m),stoi(argv[1]),root,zero(parent,m));
   cout<<root<<" visits "<<visits<<" unique_hits "<<hits.size()<<"\n";
   for(auto &[id,h]:hits)cout<<h.path<<" | "<<h.reply<<" "<<h.height<<"\n";
 }
}
