// Inspect deployed CUDA cubins without launching a search.
#include <cuda.h>
#include <iostream>
#include <string>
#include <stdexcept>

static void check(CUresult r){
    if(r==CUDA_SUCCESS)return;
    const char *detail=nullptr;
    cuGetErrorString(r,&detail);
    throw std::runtime_error(detail?detail:"CUDA error");
}
int main(int argc,char **argv)try{
    if(argc<2)return 2;
    check(cuInit(0));
    CUdevice device;
    check(cuDeviceGet(&device,0));
    int sms,limit;
    check(cuDeviceGetAttribute(&sms,CU_DEVICE_ATTRIBUTE_MULTIPROCESSOR_COUNT,device));
    check(cuDeviceGetAttribute(&limit,CU_DEVICE_ATTRIBUTE_MAX_THREADS_PER_MULTIPROCESSOR,device));
    CUcontext ctx;
    check(cuDevicePrimaryCtxRetain(&ctx,device));
    check(cuCtxSetCurrent(ctx));
    std::cout<<"policy,tt,registers,block_size,blocks_per_sm,sm_count,threads_per_sm,occupancy_bound\n";
    int rows=0;
    for(int i=1;i<argc;++i){
        CUmodule m;
        check(cuModuleLoad(&m,argv[i]));
        unsigned n;
        check(cuModuleGetFunctionCount(&n,m));
        CUfunction *functions=new CUfunction[n];
        check(cuModuleEnumerateFunctions(functions,n,m));
        for(unsigned k=0;k<n;k++){
            auto f=functions[k];
            const char* name;
            check(cuFuncGetName(&name,f));
            std::string s=name;
            const std::string prefix="_ZN4anti5batchILNS_7BackendE";
            if(!s.starts_with(prefix)||s.find("ELj128EEE")==s.npos)continue;
            const auto backend=std::stoi(s.substr(prefix.size()));
            const auto tt=std::stoi(s.substr(s.find("ELi")+3));
            if(tt>1)continue;
            int regs;
            check(cuFuncGetAttribute(&regs,CU_FUNC_ATTRIBUTE_NUM_REGS,f));
            for(int width:{128,256}){
                int blocks;
                check(cuOccupancyMaxActiveBlocksPerMultiprocessor(&blocks,f,width,0));
                std::cout<<backend<<','<<tt<<','<<regs<<','<<width<<','<<blocks<<','
                         <<sms<<','<<limit<<','<<double(width*blocks)/limit<<'\n';
                ++rows;
            }
        }
        delete[] functions;
        check(cuModuleUnload(m));
    }
    check(cuDevicePrimaryCtxRelease(device));
    return rows==16?0:1;
}catch(const std::exception &e){
    std::cerr<<e.what()<<'\n';
    return 1;
}
