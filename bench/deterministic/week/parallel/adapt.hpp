// A checked donor provides a move template. Winning steps propose one
// move, losing steps enumerate the target's complete legal list again.
// A changed position can invalidate every edge. Only fully replayed
// replacements are candidates for the output.
struct Sketch {
    struct Edge { string_view move; int next; };
    struct Node { bool win; vector<Edge> edges; };
    vector<Node> nodes;
    unsigned fuel=0;
    bool eat(string_view& s,string_view token){
        if(!s.starts_with(token))return false;
        s.remove_prefix(token.size());return true;
    }
    void require(string_view& s,string_view token){
        if(!eat(s,token))throw runtime_error("template syntax");
    }
    int parseNode(string_view& s){
        int id=int(nodes.size());
        require(s,R"({"outcome":")");
        bool won=eat(s,"win");
        if(!won)require(s,"loss");
        nodes.push_back({won,{}});
        require(s,R"(","children":[)");
        if(eat(s,"]}"))return id;
        do{
            require(s,R"({"move":")");
            auto u=s.substr(0,s.find('"'));
            s.remove_prefix(u.size());
            require(s,R"(","proof":)");
            int child=parseNode(s);
            nodes[id].edges.push_back({u,child});
            require(s,"}");
        }while(eat(s,","));
        require(s,"]}");
        return id;
    }
    explicit Sketch(const Proof& src){
        nodes.reserve(src.nodes);
        string_view data=src.json;
        parseNode(data);
        if(!data.empty()||nodes.size()!=src.nodes)throw runtime_error("bad outline");
    }
    string output;
    bool write(const Position& b,int n){
        if(!fuel)return false;
        --fuel;
        auto& node=nodes[n];
        auto moves=legal(b);
        bool opp=false;
        for(auto pc:b.squares)if(pc&&color(pc)!=b.side)opp=true;
        output+=node.win?R"({"outcome":"win","children":[)":R"({"outcome":"loss","children":[)";
        if(!opp||!moves.count){
            output+="]}";
            return node.win==opp;
        }
        if(node.edges.empty())return false;
        // Prefer the exact UCI move. For a displaced pawn or a changed
        // mandatory capture, also try the same destination, then origin.
        auto attempt=[&](Move m,const string& text,int child){
            auto before=output.size();
            output+=R"({"move":")";output+=text;output+=R"(","proof":)";
            if(write(play(b,m),child)){output+='}';return true;}
            output.resize(before);
            return false;
        };
        auto cost=[&](string_view u,string_view v){
            if(u==v)return 0;
            if(u.substr(2)==v.substr(2))return 1;
            if(u.substr(0,2)==v.substr(0,2))return 2;
            return 3;
        };
        if(node.win){
            const auto& edge=node.edges.front();
            for(int c=0;c<=(moves.count<=3?3:2);++c){
                for(int i=0;i<moves.count;++i){
                    auto m=moves.items[i];
                    auto u=Replay::uci(m);
                    if(cost(u,edge.move)==c&&attempt(m,u,edge.next)){
                        output+="]}";return true;
                    }
                }
            }
            return false;
        }
        for(int i=0;i<moves.count;++i){
            if(i)output+=',';
            auto m=moves.items[i];
            auto u=Replay::uci(m);
            bool ok=false;
            for(int c=0;c<=(node.edges.size()<=3?3:2)&&!ok;++c)
                for(auto& edge:node.edges)
                    if(cost(u,edge.move)==c&&attempt(m,u,edge.next)){ok=true;break;}
            if(!ok)return false;
        }
        output+="]}";return true;
    }
    bool tryTarget(const Position& b){
        if(nodes.size()>100000)return false;
        fuel=unsigned(nodes.size()*4+80);
        output.clear();
        return write(b,0);
    }
};
