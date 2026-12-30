// The graph must avoid the union of all prior placements. Transfer the
// maximum prefix length and the maximum incoming quiet clock separately.
#define FORWARD_LIBRARY
#include "../forward/verify.cpp"
int main(int argc,char** argv) try {
    require(argc==2);
    ifstream input(argv[1]);
    require(bool(input));
    Verifier v(input);
    set<string> seen;
    vector<string> keys;
    unsigned depth=0,quiet=0;
    State root{};
    string key;
    while(getline(cin,key)){
        require(seen.insert(key).second);
        Audit history{{},{}};
        auto s=history.start(key);
        if(keys.empty())root=s;
        require(encode(s.board)==encode(root.board));
        quiet=max(quiet,unsigned(s.quiet));
        depth=max(depth,unsigned(history.path.size()));
        for(const auto& b:history.path)v.prefix.insert(encode(b).placement());
        keys.push_back(key);
    }
    require(cin.eof()&&!cin.bad()&&!keys.empty());
    auto id=v.walk(root,depth);
    auto height=v.graph.validate(depth,quiet);
    require(input.peek()==EOF&&!input.bad());
    for(auto& k:keys)
        cout<<k<<'\t'<<(root.board.turn==Winner?1:-1)<<'\t'
            <<decimal(v.graph.at(id).size)<<'\t'<<v.graph.length<<'\t'
            <<v.choices<<'\t'<<height<<'\n';
    require(bool(cout.flush()));
} catch(const exception& e) {
    cerr<<e.what()<<'\n';return 1;
}
