#pragma once
// Run only under the resident worker's single-writer lock. Retain offsets
// and replay results for an identical journal prefix. New rows are scanned
// in append order, including replacements of keys already seen.
#if __has_include(<openssl/sha.h>)
#include <openssl/sha.h>
#else
extern "C" unsigned char *SHA256(const unsigned char *,size_t,unsigned char *);
#endif
struct PrefixCache {
    using Block = std::array<unsigned char,32>;
    static constexpr size_t stride=4u<<20;
    struct Evidence {std::streamoff offset=-1; size_t cost=0; int sign=0;};
    std::vector<Evidence> entries;
    std::vector<Block> blocks;
    size_t checkedBytes=0;
    std::string path;
    bool retained=false;

    // Only full blocks are checked in parallel. An append can extend the
    // last short block, so compare that prefix at its original length.
    bool hashRange(const char *data,size_t bytes,size_t first,bool compare) {
        const size_t n=(bytes+stride-1)/stride;
        if(!compare)blocks.resize(n);
        int bad=0,failed=0;
        #pragma omp parallel for num_threads(4) reduction(|:bad,failed) if(n>first+8)
        for(size_t i=first;i<n;i++){
            Block digest{};
            const auto* start=reinterpret_cast<const unsigned char*>(data+i*stride);
            if(!SHA256(start,std::min(stride,bytes-i*stride),digest.data()))failed=1;
            if(compare)bad|=(digest!=blocks[i]);
            else blocks[i]=digest;
        }
        if(failed)throw std::runtime_error("prefix digest failed");
        return !bad;
    }
    size_t resume(const std::string& name,const char* data,size_t bytes) {
        retained=path==name && checkedBytes && bytes>=checkedBytes &&
                 hashRange(data,checkedBytes,0,true);
        if(!retained){
            entries.clear();
            blocks.clear();
            checkedBytes=0;
        }
        path=name;
        return checkedBytes;
    }
    void seal(const char* data,size_t valid){
        if(valid!=checkedBytes)hashRange(data,valid,checkedBytes/stride,false);
        checkedBytes=valid;
    }
};
inline PrefixCache prefixCache;
