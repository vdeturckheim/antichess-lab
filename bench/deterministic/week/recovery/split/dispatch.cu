// Reuse an arena between pilot and follow-up waves of the same trial.
// All jobs remain isolated. No cached result or live tree crosses a wave.
#include "split_kernels.cuh"

namespace split_run {
constexpr unsigned width=128, maxSlots=46000000, packCap=500000;
struct Arena {
    Board *input=alloc<Board>(width);
    Tables *lookup=alloc<Tables>(1);
    State *states=alloc<State>(width);
    Node *tree=alloc<Node>(maxSlots);
    unsigned *pending=alloc<unsigned>(maxSlots);
    unsigned *lengths=alloc<unsigned>(width);
    Node *packed=alloc<Node>(maxSlots);
    cudaEvent_t start,stop;
    Arena(){
        check(cudaEventCreate(&start));
        check(cudaEventCreate(&stop));
        check(cudaMemcpy(lookup,&tables,sizeof tables,cudaMemcpyHostToDevice));
    }
    double elapsed(){
        check(cudaGetLastError());
        check(cudaEventRecord(stop));
        check(cudaEventSynchronize(stop));
        float ms;
        check(cudaEventElapsedTime(&ms,start,stop));
        return ms*1000.;
    }
    void wave(const string& path,const string& dir,unsigned stride,unsigned depth,unsigned side){
        ifstream stream(path);
        vector<string> keys;
        vector<Board> boards;
        string key;
        while(getline(stream,key)){
            if(!keys.empty() && (keys.back()>=key || key.starts_with(keys.back())))
                throw runtime_error("expected disjoint sorted histories");
            Replay r{{},{}};
            boards.emplace_back(follow(key,r).board);
            keys.push_back(key);
        }
        if(!stream.eof()||keys.empty()||keys.size()>8192||
           stride<256||keys.size()*stride>maxSlots||depth>16||side>1)
            throw runtime_error("invalid wave");
        if(!filesystem::create_directory(dir))throw runtime_error("fresh directory required");
        Export out(dir);
        uint64_t expanded=0,overflow=0;
        double searchUs=0,packUs=0;
        const auto limit=min(packCap,stride);
        for(size_t i=0;i<keys.size();i+=width){
            const unsigned count=min<size_t>(width,keys.size()-i);
            vector<State> stats(count);
            vector<unsigned> sizes(count);
            check(cudaMemcpy(input,boards.data()+i,count*sizeof(Board),cudaMemcpyHostToDevice));
            check(cudaMemset(states,0,count*sizeof(State)));
            check(cudaEventRecord(start));
            batch<Backend::counter,0><<<count,128>>>(input,states,tree,pending,lookup,stride,nullptr,1,0);
            searchUs+=elapsed();
            check(cudaEventRecord(start));
            packCut<<<count,128>>>(tree,packed,lengths,input,stride,limit,depth,side);
            packUs+=elapsed();
            check(cudaMemcpy(stats.data(),states,count*sizeof(State),cudaMemcpyDeviceToHost));
            check(cudaMemcpy(sizes.data(),lengths,count*sizeof(unsigned),cudaMemcpyDeviceToHost));
            for(unsigned j=0;j<count;++j){
                expanded+=stats[j].expanded;
                if(!sizes[j])throw runtime_error("invalid packed tree");
                if(sizes[j]>limit){++overflow;continue;}
                vector<Node> local(sizes[j]);
                check(cudaMemcpy(local.data(),packed+size_t(j)*limit,
                                 local.size()*sizeof(Node),cudaMemcpyDeviceToHost));
                out.walk(local,0,keys[i+j],0);
            }
        }
        out.flush();
        cout<<keys.size()<<'\t'<<expanded<<'\t'<<out.solved<<'\t'<<out.subtrees<<'\t'
            <<out.gaps<<'\t'<<out.rejected<<'\t'<<overflow<<'\t'<<out.nodes<<'\t'
            <<uint64_t(searchUs)<<'\t'<<uint64_t(packUs)<<endl;
        if(!cout)throw runtime_error("write summary");
    }
};
}
int main()try{
    check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
    split_run::Arena arena;
    string line;
    while(getline(cin,line)){
        if(line=="stop")return 0;
        istringstream in(line);
        unsigned slots,depth,side;
        string input,dir,extra;
        if(!(in>>slots>>depth>>side>>input>>dir)||in>>extra)
            throw runtime_error("expected slots depth side input output");
        arena.wave(input,dir,slots,depth,side);
    }
    throw runtime_error("missing stop");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
