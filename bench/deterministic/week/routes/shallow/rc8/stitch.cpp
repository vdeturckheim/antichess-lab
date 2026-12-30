// Merge a selected forest of candidate streams. This does not certify a win.
// Reuse the exact board key and UCI ordering of the certificate codec.
#define main codec_main
#include "../../../recovery/strike/ten-g3/pilot/ranks.cpp"
#undef main
#include <fstream>
#include <filesystem>
#include <sstream>

namespace {
struct Node {
    unsigned epoch = 0;
    uint16_t local = 0, best = 65535;
    Move choice{};
};
struct Merge {
    StableTable<Key,Node,Hash> table;
    unsigned epoch=0, side=0, holes=0;
    size_t visits=0;
    bool writing=false;
    string path;
    ifstream stream;

    // Each input DAG elides repeats within that stream only. An epoch
    // gives each traversal a fresh seen set without allocating it again.
    unsigned walk(const Board& b, unsigned depth=0) {
        require(depth<=512);
        auto& n=table[identify(b)];
        if(n.epoch==epoch) {
            require(n.local!=65535);
            return n.local;
        }
        ++visits;
        n.epoch=epoch;
        n.local=65535;
        unsigned height=0;
        MoveBuffer<MaxMoves> a;
        expand(b,tables,a);
        require(a.count<=MaxMoves);
        auto descend=[&](Move m) {
            auto old=path.size();
            if(writing)path+=uci(m);
            height=max(height,1+walk(b.after(m),depth+1));
            path.resize(old);
        };
        if(a.count<=0)require((a.count==0)==(b.turn==side));
        else if(b.turn==side) {
            if(writing && n.best==65535) {
                cerr<<"missing\t"<<path<<'\n';
                ++holes;
            } else {
                string text;
                if(!writing)require(bool(getline(stream,text))&&!stream.eof());
                int j=0;
                while(j<a.count && (writing ? order(a.moves[j])!=order(n.choice)
                                            : uci(a.moves[j])!=text))++j;
                require(j<a.count);
                Move m=a.moves[j];
                if(writing)cout<<uci(m)<<'\n';
                descend(m);
                if(!writing && (height<n.best ||
                   (height==n.best && order(m)<order(n.choice)))) {
                    n.best=height;
                    n.choice=m;
                }
            }
        } else {
            sort(a.moves,a.moves+a.count,[](Move x,Move y){return order(x)<order(y);});
            for(int j=0;j<a.count;++j)descend(a.moves[j]);
        }
        n.local=height;
        return height;
    }

    void attach(const string& root,const string& key,const filesystem::path& file) {
        require(key.starts_with(root));
        Audit audit{{},{}};
        auto start=audit.start(key);
        size_t offset=1;
        for(const Board& b:audit.path) {
            auto moves=State{b}.moves();
            auto it=find_if(moves.begin(),moves.end(),[&](Move m){
                return string_view(key).substr(offset).starts_with(uci(m));
            });
            require(it!=moves.end());
            if(offset>=root.size() && b.turn==side) {
                auto& n=table[identify(b)];
                // Prefix hints have the lowest priority. Reject a forest
                // that asks for two different unproved moves at one board.
                if(n.best==65534)require(order(n.choice)==order(*it));
                if(n.best==65535){n.best=65534;n.choice=*it;}
            }
            offset+=uci(*it).size();
        }
        require(offset==key.size() && ++epoch);
        stream.open(file);
        require(stream.is_open());
        walk(start.board);
        require(stream.peek()==EOF&&!stream.bad());
        stream.close();
    }
};
}
int main(int argc,char** argv)try{
    if(argc!=5)throw runtime_error("usage: stitch white|black ROOT MANIFEST DAG_DIRECTORY");
    ios::sync_with_stdio(false);
    string side=argv[1],root=argv[2],line;
    require(side=="white"||side=="black");
    Audit audit{{},{}};
    auto b=audit.start(root);
    Merge s;
    s.side=side=="black";
    ifstream in(argv[3]);
    unsigned row=0;
    while(getline(in,line)){
        string k;
        int present;
        istringstream fields(line);
        require(bool(fields>>k>>present)&&present==1);
        s.attach(root,k,filesystem::path(argv[4])/(to_string(++row)+".dag"));
    }
    require(in.eof()&&!in.bad()&&row&&++s.epoch);
    s.writing=true;
    s.path=root;
    s.visits=0;
    s.walk(b.board);
    require(bool(cout.flush()));
    cerr<<"inputs\t"<<row<<"\tunique\t"<<s.table.size()<<"\toutput\t"<<s.visits<<"\tgaps\t"<<s.holes<<'\n';
    return s.holes?2:0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
