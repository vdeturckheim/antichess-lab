#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
int main(int argc,char**argv) {
    if (argc < 2) return 2;
    std::string k = argv[1], json, m;
    if (argc == 2 && !getline(std::cin,json)) return 3;
    size_t off = 0;
    for (int ply=0;ply<50;++ply) {
        Replay r{{},{}};
        auto p=follow(k,r).board;
        auto ml=legal(p);
        if (!ml.count) break;
        if(!p.side && (ply == 1 || ml.count>=10)) {
            std::cout<<k<<" B "<<(ply==1?"reply":"wide")<<'\n';
            if(ml.count>=10) break;
        }
        if(argc==2) {
            auto a=json.find("\"move\":\"",off);
            if(a==std::string::npos) break;
            a+=8;
            off=json.find('"',a);
            m=json.substr(a,off-a);
        } else if(p.side) {
            if(!std::getline(std::cin,m)) return 4;
        } else {
            m="z";
            for(int i=0;i<ml.count;i++)
                m=std::min(m,Replay::uci(ml.items[i]));
        }
        k+=m;
    }
}
