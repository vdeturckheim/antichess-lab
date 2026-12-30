// A row holds 64 placements of the second Black mobile piece. Kings
// have no royal restrictions. A blocked pawn must still capture diagonally.
#include "layout.hpp"
#include <cuda_runtime.h>
#include <bit>
#include <omp.h>

namespace {
using namespace lock7;
constexpr Bits A=0x0101010101010101ULL, H=A<<7;
HD inline Bits jump(Bits v,int type){
    Bits left=(v&~A)>>1, right=(v&~H)<<1;
    Bits a=left|right;
    if(type==King){Bits b=v|a;return a|(b<<8)|(b>>8);}
    Bits c=((left&~A)>>1)|((right&~H)<<1);
    return (a<<16)|(a>>16)|(c<<8)|(c>>8);
}
HD inline Mask step(const Row& r,const Mask* prev,Mask q,unsigned x,int extra){
    auto answer=prev[x];
    const unsigned h=x%64;
    if(q.w&~answer.w){
        Bits can=0;
        for(unsigned i=0;i<r.count;i++)can|=prev[r.next[i]*64+h].b;
        answer.w|=q.w&can;
    }
    if(q.b&~answer.b){
        // For each candidate placement j, mark any escape from the
        // previous White set. The moving piece cannot land on its ally.
        const Bits free=~(r.white|bp|bit(h));
        Bits escape=jump(free&~prev[x].w,extra);
        for(Bits a=jump(bit(h),King)&free;a;a&=a-1){
            int to=low(a);
            escape|=~(prev[(x&~63u)+to].w|bit(to));
        }
        answer.b|=q.b&~escape;
    }
    return answer;
}
__global__ void advanceAll(const Row* rows,const Mask* prev,const Mask* quiet,
                          Mask* next,unsigned* changed,int extra){
    unsigned x=blockIdx.x*blockDim.x+threadIdx.x;
    if(x>=Words)return;
    Mask v=step(rows[x/64],prev,quiet[x],x,extra);
    next[x]=v;
    bool fresh=(v.w!=prev[x].w || v.b!=prev[x].b);
    if(__any_sync(0xffffffffu,fresh) && !(threadIdx.x%32))atomicExch(changed,1u);
}
void cudaOK(cudaError_t e){if(e!=cudaSuccess)throw std::runtime_error(cudaGetErrorString(e));}
template<class T> struct GPU {
    T* ptr{};
    explicit GPU(size_t count){cudaOK(cudaMalloc(&ptr,count*sizeof(T)));}
    GPU(const GPU&)=delete;
    ~GPU(){cudaFree(ptr);}
    void copy(const vector<T>& a){
        cudaOK(cudaMemcpy(ptr,a.data(),sizeof(T)*a.size(),cudaMemcpyHostToDevice));
    }
};
// Optional penultimate mask for a one-step audit even at the clock cap.
void checkpoint(const vector<Mask>& prev,int extra){
    if(const char* path=getenv("LOCK_PREV")){
        std::ofstream out(path,std::ios::binary);
        out.put(char(extra+tag));save(out,prev);check(bool(out.flush()),"checkpoint failed");
    }
}
int gpu(const Geometry& g,const vector<Mask>& start,const vector<Mask>& quiet,
        int extra,vector<Mask>& result){
    static_assert(Words%256==0);
    GPU<Row> r(Rows);
    GPU<Mask> a(Words),b(Words),q(Words);
    GPU<unsigned> changed(1);
    r.copy(g.row);a.copy(start);q.copy(quiet);
    unsigned more=1;
    int d=1;
    double t=seconds();
    while(more && d<99){
        cudaOK(cudaMemset(changed.ptr,0,sizeof(unsigned)));
        advanceAll<<<Words/256,256>>>(r.ptr,a.ptr,q.ptr,b.ptr,changed.ptr,extra);
        cudaOK(cudaGetLastError());
        cudaOK(cudaMemcpy(&more,changed.ptr,sizeof(more),cudaMemcpyDeviceToHost));
        std::swap(a.ptr,b.ptr);
        ++d;
    }
    std::cerr<<"device_sweeps\t"<<d-1<<'\t'<<seconds()-t<<'\n';
    std::cerr<<"fixed_point_observed\t"<<!more<<'\n';
    if(getenv("LOCK_PREV")){
        cudaOK(cudaMemcpy(result.data(),b.ptr,Words*sizeof(Mask),cudaMemcpyDeviceToHost));
        checkpoint(result,extra);
    }
    cudaOK(cudaMemcpy(result.data(),a.ptr,Words*sizeof(Mask),cudaMemcpyDeviceToHost));
    return d;
}
int cpu(const Geometry& g,const vector<Mask>& start,const vector<Mask>& quiet,
        int extra,vector<Mask>& result){
    auto prev=start;
    bool more=true;
    int d=1;
    while(more && d<99){
        more=false;
        #pragma omp parallel for reduction(||:more) schedule(static)
        for(unsigned x=0;x<Words;x++){
            auto v=step(g.row[x/64],prev.data(),quiet[x],x,extra);
            more=more || v.w!=prev[x].w || v.b!=prev[x].b;
            result[x]=v;
        }
        prev.swap(result);
        ++d;
    }
    checkpoint(result,extra);
    prev.swap(result);
    std::cerr<<"fixed_point_observed\t"<<!more<<'\n';
    return d;
}

// Independent scalar reference from the two unlabelled Black kings.
void audit(const Geometry& g,const vector<Mask>& result,const char* path){
    size_t cells=size_t(Rows)*Pairs;
    vector<uint8_t> white(cells),black(cells);
    std::ifstream in(path,std::ios::binary);transfer(in,white);transfer(in,black);
    check(in.peek()==EOF,"extra reference data");
    uint64_t compared=0;
    for(unsigned r=0;r<Rows;r++){
        const auto& row=g.row[r];
        if(!row.count)continue;
        for(unsigned h=0;h<64;h++){
            Bits occ=row.white|bp|bit(h);
            if((row.white|bp)&bit(h))continue;
            auto v=result[r*64+h];
            check(!((v.w|v.b)&occ),"invalid marked placement");
            for(Bits a=~occ;a;a&=a-1){
                auto j=low(a);
                unsigned ix=r*Pairs+g.idx[h][j];
                bool w=white[ix]>0 && white[ix]<=99;
                bool b=black[ix]>0 && black[ix]<=99;
                if(w!=bool(v.w&bit(j)) || b!=bool(v.b&bit(j))){
                    std::cerr<<"difference "<<r<<' '<<h<<' '<<j<<' '<<w<<' '<<b<<'\n';
                    throw std::runtime_error("scalar reference mismatch");
                }
                compared+=2;
            }
        }
    }
    check(compared==776520240,"audit coverage");
    std::cout<<"audited\t"<<compared<<'\n';
}
}
int main(int argc,char**argv)try{
    check(argc==4 || argc==5,"propagate cpu|cuda SEED OUTPUT [KK_REFERENCE]");
    std::string backend=argv[1];
    check(backend=="cpu"||backend=="cuda","backend");
    Geometry g;
    for(int type:{King,Knight})for(unsigned j=0;j<64;j++)
        check(jump(bit(j),type)==tables.attacks[type][j],"jump geometry");
    vector<Mask> roots(Words),quiet(Words),result(Words);
    std::ifstream in(argv[2],std::ios::binary);
    int extra=in.get()-int(tag);
    check(extra==Knight||extra==King,"material");
    transfer(in,roots);transfer(in,quiet);
    check(in.peek()==EOF,"trailing data");
    double t=seconds();
    int d=backend=="cpu"?cpu(g,roots,quiet,extra,result):gpu(g,roots,quiet,extra,result);
    double elapsed=seconds()-t;
    uint64_t w=0,b=0;
    for(auto v:result){w+=__builtin_popcountll(v.w);b+=__builtin_popcountll(v.b);}
    std::cout<<backend<<'\t'<<omp_get_max_threads()<<'\t'<<d-1<<'\t'<<w<<'\t'<<b<<'\t'<<elapsed<<'\n';
    if(argc==5){check(extra==King && layer==45,"wrong comparison material");audit(g,result,argv[4]);}
    std::ofstream out(argv[3],std::ios::binary);
    out.put(char(extra+tag));save(out,result);check(bool(out.flush()),"write error");
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
