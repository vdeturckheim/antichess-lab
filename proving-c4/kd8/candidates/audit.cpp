#include "prefix.hpp"
int main(){
    auto root=afterKd8();
    string key,json;
    map<string,map<string,bool>> outcomes;
    size_t nodes=0;
    while(getline(cin,key,'\t')){
        if(!getline(cin,json)||key.size()!=13||!key.starts_with("xe8d8"))return 1;
        string white=key.substr(5,4),black=key.substr(9);
        auto p=root.next(white).next(black);
        Replay replay{json};
        replay.path=p.path;
        bool win=replay.check(p.board,p.clock);
        if(!replay.json.empty()||!outcomes[white].emplace(black,win).second)return 2;
        nodes+=replay.nodes;
    }
    auto moves=legal(root.board);
    cout<<"white,white_wins,white_losses,unknown,black_witness\n";
    int losses=0;
    for(int i=0;i<moves.count;i++){
        auto white=Replay::uci(moves.items[i]);
        int count=legal(root.next(white).board).count;
        int wins=0;
        string witness;
        for(auto &[reply,win]:outcomes[white]){
            wins+=win;
            if(!win&&witness.empty())witness=reply;
        }
        losses+=!witness.empty();
        cout<<white<<','<<wins<<','<<outcomes[white].size()-wins<<','
            <<count-outcomes[white].size()<<','<<witness<<'\n';
    }
    cerr<<nodes<<" nodes, "<<losses<<" refutations\n";
}
