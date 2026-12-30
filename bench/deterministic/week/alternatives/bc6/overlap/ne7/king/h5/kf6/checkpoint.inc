// Included in Search. The input must be a prefix of the same DFS walk.
// It prescribes moves, never outcomes, clocks, table values or node IDs.
    ifstream donor;
    bool restoring=false;
    void checkpoint(const filesystem::path& dst, const string& root) {
        auto tag=root+" "+to_string(side);
        if(auto from=getenv("RESUME_DIR")){
            filesystem::path prior(from);
            ifstream id(prior/"root");
            string key;
            if(!getline(id,key) || key!=tag)throw runtime_error("checkpoint root mismatch");
            donor.open(prior/"checkpoint");
            if(!donor)throw runtime_error("checkpoint missing");
            restoring=true;
        }
        ofstream out(dst/"root");
        out<<tag<<'\n';
        out.close();
        if(!out)throw runtime_error("could not persist root");
    }
    bool replay(const Board& b, Key key, unsigned depth, const MoveBuffer<MaxMoves>& list){
        if(!restoring)return false;
        string action;
        if(!getline(donor,action)){
            if(!donor.eof() || donor.bad())throw runtime_error("checkpoint read failed");
            restoring=false;
            cerr<<"restored "<<choices<<" choices at depth "<<depth<<'\n';
            return false;
        }
        if(donor.eof())throw runtime_error("truncated checkpoint move");
        int i=0;
        while(i<list.count && uci(list.moves[i])!=action)++i;
        if(i==list.count)throw runtime_error("illegal checkpoint move");
        ++choices;
        out<<action<<'\n';
        write(b.after(list.moves[i]),depth+1);
        marked.at(key)=true;
        return true;
    }
