// Trusted, disposable local scheduling cache. The independent verifier
// and creation of joined proofs never consult it.
#include <unordered_map>
#include <array>
#if __has_include(<openssl/sha.h>)
#include <openssl/sha.h>
#else
// GB10 images ship libcrypto.so.3 without the development package.
extern "C" unsigned char *SHA256(const unsigned char *,size_t,unsigned char *);
#endif
struct Memo {
    using Digest = std::array<unsigned char,32>;
    struct Record {
        Digest sum;
        uint64_t nodes;
        int sign;
    };
    std::unordered_map<std::string,Record> prior;
    std::string path;
    std::ofstream next;
    size_t hits=0, checked=0;
    explicit Memo(const std::string& out):path(out+"/lift.memo") {
#ifdef REUSE_PREFIX
        if(prefixCache.retained)return;
#endif
        std::ifstream prev(path,std::ios::binary);
        std::string k;
        Record rec{};
        while(std::getline(prev,k,'\0') && prev.read(reinterpret_cast<char*>(&rec),sizeof rec))
            prior.emplace(k,rec);
        next.open(path+".tmp",std::ios::binary|std::ios::trunc);
    }
    Digest digest(const std::string& fen,const std::string& json,int sign,uint64_t cost) {
        std::string prefix=std::string(__DATE__ " " __TIME__)+":"+fen+":"+
            std::to_string(sign)+":"+std::to_string(cost)+":";
        Digest result{};
        prefix.append(json);
        if(!SHA256(reinterpret_cast<const unsigned char*>(prefix.data()),prefix.size(),result.data()))
            throw std::runtime_error("digest failed");
        return result;
    }
    int check(const std::string& k,Value& v,const std::string& json) {
        auto it=prior.find(k);
        Record r{};
        if(it!=prior.end() && (it->second.sign==1||it->second.sign==-1)
           && digest(v.fen,json,it->second.sign,it->second.nodes)==it->second.sum) {
            r=it->second;
            v.cost=r.nodes;
            ++hits;
        } else {
            r.sign=replay(v,json);
            r.nodes=v.cost;
            r.sum=digest(v.fen,json,r.sign,r.nodes);
            ++checked;
        }
#ifdef REUSE_PREFIX
        if(prefixCache.retained)return r.sign;
#endif
        next.write(k.c_str(),k.size()+1);
        next.write(reinterpret_cast<const char*>(&r),sizeof r);
        return r.sign;
    }
    void finish() {
#ifdef REUSE_PREFIX
        if(prefixCache.retained)return;
#endif
        next.close();
        if(next) std::filesystem::rename(path+".tmp",path);
        std::cerr<<"memo hits "<<hits<<" replays "<<checked<<'\n';
    }
};
