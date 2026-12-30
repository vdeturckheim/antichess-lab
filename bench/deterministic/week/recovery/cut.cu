// Recover disjoint, fully replayable certificates from an unfinished search.
// The GPU never supplies an outcome for an unfinished node.
#define ANTICHESS_BATCH_LIBRARY
#include "../../../../tests/batch.cu"
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include <filesystem>
#include <set>
using namespace std;
namespace recovery {
__device__ unsigned choosePartial(const Node* tree, Node n) {
    unsigned pick=~0u;
    for(unsigned j=n.first;j<n.first+n.count;++j){
        auto& child=tree[j];
        if(!child.proof)continue;
        if(!child.disproof)return j;
        if(pick==~0u ||
           uint64_t(child.proof+1)*(tree[pick].disproof+1)>
           uint64_t(tree[pick].proof+1)*(child.disproof+1))pick=j;
    }
    return pick;
}
// One block per root, one thread per live node in this breadth layer.
// Truncation invalidates this entire export. Packed unknowns at the cut
// can only be used as job proposals. Solved subtrees continue to terminals.
__global__ void packCut(const Node* tree,Node* out,unsigned* sizes,const Board* roots,
                        unsigned stride,unsigned maxPacked,unsigned depthLimit,unsigned side){
    unsigned i=blockIdx.x;
    unsigned base=i*stride;
    out+=size_t(i)*maxPacked;
    __shared__ unsigned first,end,tail,error;
    if(!threadIdx.x){
        out[0]=tree[base];
        first=0;end=tail=1;error=0;
    }
    __syncthreads();
    for(unsigned d=0;first<end && end<=maxPacked;++d){
        for(unsigned j=first+threadIdx.x;j<end;j+=blockDim.x){
            Node n=out[j];
            if(!n.count)continue;
            if(!n.solved() && d>=depthLimit){out[j].count=0;continue;}
            if(n.first<base || n.first>=base+stride || n.count>base+stride-n.first){
                atomicExch(&error,1u);continue;
            }
            unsigned at=n.first,count=n.count;
            if(!n.proof){
                while(at<n.first+n.count && tree[at].disproof)++at;
                if(at==n.first+n.count){atomicExch(&error,1u);continue;}
                count=1;
            }else if(!n.solved() && (roots[i].turn^(d&1))==side){
                at=choosePartial(tree,n);
                if(at==~0u){out[j].count=0;continue;}
                count=1;
            }
            unsigned dst=atomicAdd(&tail,count);
            if(dst+count>maxPacked)continue;
            out[j].first=dst;
            out[j].count=count;
            for(unsigned k=0;k<count;++k)out[dst+k]=tree[at+k];
        }
        __syncthreads();
        if(!threadIdx.x){first=end;end=error?0:tail;}
        __syncthreads();
    }
    if(!threadIdx.x)sizes[i]=error?0:tail;
}

struct Export {
    ofstream roots,proved,missing;
    unsigned rejected=0,subtrees=0,solved=0,gaps=0;
    uint64_t nodes=0;
    explicit Export(const filesystem::path& d):
        roots(d/"roots"),proved(d/"proved"),missing(d/"gaps"){}
    void walk(const vector<Node>& a,unsigned id,const string& k,unsigned d){
        if(id>=a.size() || d>512)throw runtime_error("invalid packed path");
        auto& n=a[id];
        if(n.solved()){
            Replay path{{},{}};
            Start start;
            try{start=follow(k,path);}
            catch(const runtime_error& e){
                string_view why=e.what();
                if(why!="prefix repetition" && why!="prefix too deep" && why!="prefix draw risk")throw;
                ++rejected;return;
            }
            Verifier v{a};
            v.path=std::move(path.path);
            ostringstream out;
            try{v.check(id,start.board,start.clock,out);}
            catch(const DrawRisk&){++rejected;return;}
            if(!d){roots<<k<<'\t'<<out.view()<<'\n';++solved;}
            else{proved<<k<<'\t'<<out.view()<<'\n';++subtrees;}
            nodes+=v.checked;
        }else if(n.count){
            if(n.first<=id || n.first>a.size() || n.count>a.size()-n.first)
                throw runtime_error("invalid range");
            for(unsigned j=n.first;j<n.first+n.count;++j)
                walk(a,j,k+Replay::uci(a[j].move),d+1);
        }else{
            missing<<k<<'\t'<<n.proof<<'\t'<<n.disproof<<'\n';++gaps;
        }
    }
    void flush(){
        if(!roots.flush()||!proved.flush()||!missing.flush())throw runtime_error("write failed");
    }
};
template<class T> T* alloc(size_t count){
    T* ptr=nullptr;
    check(cudaMalloc(&ptr,count*sizeof(T)));
    return ptr;
}
unsigned number(string s,unsigned lower,unsigned upper){
    size_t end;
    auto v=stoul(s,&end);
    if(end!=s.size()||v<lower||v>upper)throw runtime_error("number out of range");
    return v;
}
}
using namespace recovery;
int main(int argc,char** argv)try{
    if(argc!=6)throw runtime_error("cut SLOTS DEPTH black|white PACK_LIMIT NEW_DIR < histories");
    unsigned stride=number(argv[1],256,64000000),depth=number(argv[2],0,32);
    string side=argv[3];
    if(side!="black" && side!="white")throw runtime_error("bad target");
    unsigned limit=min(stride,number(argv[4],1,2000000));
    filesystem::path dir=argv[5];
    vector<string> keys;
    string line;
    vector<Board> boards;
    set<string> seen;
    while(getline(cin,line)){
        auto k=line.substr(0,line.find('\t'));
        if(!seen.insert(k).second)throw runtime_error("duplicate job");
        Replay r{{},{}};
        boards.emplace_back(follow(k,r).board);
        keys.push_back(k);
    }
    if(!cin.eof()||keys.empty()||keys.size()>8192)throw runtime_error("invalid job list");
    if(!filesystem::create_directory(dir))throw runtime_error("fresh directory required");
    unsigned batchSize=min<unsigned>(128,min<unsigned>(keys.size(),90000000/stride));
    check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
    auto input=alloc<Board>(batchSize);
    auto lookup=alloc<Tables>(1);
    auto states=alloc<State>(batchSize);
    auto tree=alloc<Node>(size_t(batchSize)*stride);
    auto pending=alloc<unsigned>(size_t(batchSize)*stride);
    auto lengths=alloc<unsigned>(batchSize);
    auto packed=alloc<Node>(size_t(batchSize)*limit);
    check(cudaMemcpy(lookup,&tables,sizeof tables,cudaMemcpyHostToDevice));
    cudaEvent_t start,stop;
    check(cudaEventCreate(&start));check(cudaEventCreate(&stop));
    Export result(dir);
    ofstream log(dir/"run.tsv");
    log<<"key\texpanded\tstandard_packed\tcut_packed\troot\tparts\tgaps\trejected\tnodes\n";
    uint64_t work=0,over=0;
    double search=0,control=0,extract=0;
    for(size_t offset=0;offset<keys.size();offset+=batchSize){
        const unsigned n=min<size_t>(batchSize,keys.size()-offset);
        vector<unsigned> before(n),after(n);
        vector<State> stats(n);
        check(cudaMemcpy(input,boards.data()+offset,n*sizeof(Board),cudaMemcpyHostToDevice));
        check(cudaMemset(states,0,n*sizeof(State)));
        auto time=[&](double& us){
            check(cudaGetLastError());check(cudaEventRecord(stop));check(cudaEventSynchronize(stop));
            float ms;check(cudaEventElapsedTime(&ms,start,stop));us+=1000*ms;
        };
        check(cudaEventRecord(start));
        batch<Backend::counter,0><<<n,128>>>(input,states,tree,pending,lookup,stride,nullptr,1,0);
        time(search);
        check(cudaEventRecord(start));
        packStrategy<<<n,128>>>(tree,packed,limit,lengths,stride);
        time(control);
        check(cudaMemcpy(before.data(),lengths,n*sizeof(unsigned),cudaMemcpyDeviceToHost));
        check(cudaMemcpy(stats.data(),states,n*sizeof(State),cudaMemcpyDeviceToHost));
        check(cudaEventRecord(start));
        packCut<<<n,128>>>(tree,packed,lengths,input,stride,limit,depth,side=="black");
        time(extract);
        check(cudaMemcpy(after.data(),lengths,n*sizeof(unsigned),cudaMemcpyDeviceToHost));
        for(unsigned i=0;i<n;++i){
            auto& k=keys[offset+i];
            work+=stats[i].expanded;
            if(!after[i])throw runtime_error("corrupt search tree");
            auto a=result.solved,b=result.subtrees,c=result.gaps,d=result.rejected;
            auto count=result.nodes;
            if(after[i]<=limit){
                vector<Node> local(after[i]);
                check(cudaMemcpy(local.data(),packed+size_t(i)*limit,local.size()*sizeof(Node),cudaMemcpyDeviceToHost));
                if((before[i]!=0)!=local[0].solved() || (before[i] && before[i]!=after[i]))
                    throw runtime_error("root packing mismatch");
                result.walk(local,0,k,0);
            }else ++over;
            log<<k<<'\t'<<stats[i].expanded<<'\t'<<before[i]<<'\t'<<after[i]<<'\t'
               <<result.solved-a<<'\t'<<result.subtrees-b<<'\t'<<result.gaps-c<<'\t'
               <<result.rejected-d<<'\t'<<result.nodes-count<<'\n';
        }
    }
    result.flush();
    if(!log.flush())throw runtime_error("bad metrics");
    cout<<keys.size()<<'\t'<<work<<'\t'<<result.solved<<'\t'<<result.subtrees<<'\t'<<result.gaps<<'\t'
        <<result.rejected<<'\t'<<over<<'\t'<<result.nodes<<'\t'<<uint64_t(search)<<'\t'
        <<uint64_t(control)<<'\t'<<uint64_t(extract)<<endl;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
