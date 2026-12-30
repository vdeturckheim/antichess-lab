// Reuse only move choices from the coarse proposal. No values or proof
// numbers cross the boundary between searches.
#include <unordered_map>
namespace plan_hint {
struct Key {
    Board b;
    bool operator==(const Key& y) const {
        return b.turn==y.b.turn && b.ep==y.b.ep &&
            !std::memcmp(b.side,y.b.side,sizeof b.side) &&
            !std::memcmp(b.pieces,y.b.pieces,sizeof b.pieces);
    }
};
struct Hash {
    size_t operator()(const Key& k) const {
        const auto& b=k.b;
        return (b.side[0]*0xa0761d6478bd642full) ^
               (b.side[1]*0xe7037ed1a0b428dbull) ^
               (b.pieces[Pawn]*0x8ebc6af09c88c6e3ull);
    }
};
struct Guide {
    std::unordered_map<Key, Move, Hash> choices;
    unsigned owner=0;
    size_t matches=0;
    bool restrictMoves=true;
    void load(const std::string& key,const Board& root,unsigned side){
        const char* file=std::getenv("PILOT_GUIDE");
        if(!file)return;
        owner=side;
        if(auto mode=std::getenv("PILOT_MODE")){
            std::string s(mode);
            if(s!="order" && s!="fix") throw std::runtime_error("invalid guide mode");
            restrictMoves=s=="fix";
        }
        std::ifstream in(file);
        if(!in)throw std::runtime_error("missing guide");
        for(std::string line;std::getline(in,line);){
            if(!line.starts_with(key))throw std::runtime_error("wrong guide root");
            Board b=root;
            size_t pos=key.size();
            while(pos<line.size()){
                MoveBuffer<MaxMoves> list;
                expand(b,tables,list);
                if(list.count<=0 || list.count>MaxMoves)
                    throw std::runtime_error("invalid guide continuation");
                int j=0;
                for(; j<list.count; ++j){
                    auto text=uci(list.moves[j]);
                    if(line.compare(pos,text.size(),text)==0){pos+=text.size();break;}
                }
                if(j==list.count)throw std::runtime_error("illegal guide move");
                const Move m=list.moves[j];
                if(unsigned(b.turn)==owner && list.count>1){
                    auto [it,inserted]=choices.try_emplace(Key{b},m);
                    if(!inserted && pack(it->second)!=pack(m))
                        throw std::runtime_error("conflicting guide choices");
                }
                b=b.after(m);
            }
        }
        if(!in.eof() || in.bad() || choices.empty())throw std::runtime_error("empty or incomplete guide");
    }
    void apply(const Board& b,MoveBuffer<MaxMoves>& list){
        if(unsigned(b.turn)!=owner || list.count<2 || list.count>MaxMoves || choices.empty())return;
        auto x=choices.find(Key{b});
        if(x==choices.end())return;
        int i=0;
        while(i<list.count && pack(list.moves[i])!=pack(x->second))++i;
        if(i==list.count)throw std::runtime_error("guide mismatch");
        // Initial expansion and implicit-sibling regeneration must agree.
        std::rotate(list.moves,list.moves+i,list.moves+i+1);
        if(restrictMoves)list.count=1;
        ++matches;
    }
};
} // namespace plan_hint
