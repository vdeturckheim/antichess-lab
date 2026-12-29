// Run inside an isolated, extracted results0 directory. Input is the trusted
// repository manifest. The original DAG verifier must pass before expansion.
#define CERT_LIBRARY
#include "bench/hard-search/check-dag.cpp"
using namespace std;
using namespace anti;
void write(const Position& p,const cert::Replay& book){
    cout<<(p.side?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)");
    auto& state=book.states.at(cert::identity(p));
    if(state.height){
        auto moves=legal(p);
        if(p.side){
            moves.items[0]=state.choice;
            moves.count=1;
        }
        for(int j=0;j<moves.count;++j){
            if(j)cout<<',';
            auto m=moves.items[j];
            cout<<"{\"move\":\""<<cert::code(m)<<"\",\"proof\":";
            write(play(p,m),book);
            cout<<'}';
        }
    }
    cout<<"]}";
}
int main() try{
    string line;
    while(getline(cin,line)){
        istringstream row(line);
        string file,side,uci,key="x";
        uint64_t size;
        if(!(row>>file>>side>>size))return 1;
        if(!file.ends_with(".dag"))continue;
        if(side!="black"||file.starts_with('/')||file.find("..")!=string::npos)return 2;
        auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
        int clock=0;
        while(row>>uci){
            auto moves=legal(p);
            int j=0;
            while(j<moves.count&&cert::code(moves.items[j])!=uci)++j;
            if(j==moves.count)return 3;
            auto m=moves.items[j];
            key+=uci;
            clock=cert::zero(p,m)?0:clock+1;
            p=play(p,m);
        }
        ifstream in(file);
        cert::Replay book{in};
        if(!in||book.verify(p,clock).size!=size)return 4;
        cout<<key<<'\t';
        write(p,book);
        cout<<'\n';
    }
    return cin.eof()&&cout.flush()?0:5;
}catch(const exception& e){cerr<<e.what()<<'\n';return 6;}
