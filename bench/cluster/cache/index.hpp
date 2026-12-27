#pragma once
#include <bits/stdc++.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#define REPLAY_SUBTREE
#define main replay_cli
#include "tests/replay.cpp"
#undef main
using namespace std;
struct Mapping {
    size_t n;
    char *data;
    Mapping(const char *path, size_t size=0) {
        int fd=open(path,size?O_CREAT|O_RDWR:O_RDONLY,0600);
        struct stat st;
        if(fd<0||fstat(fd,&st)) throw runtime_error(path);
        if(size && st.st_size && size!=size_t(st.st_size))throw runtime_error("index size");
        if(size && !st.st_size && ftruncate(fd,size))throw runtime_error("resize");
        n=size?size:st.st_size;
        data=(char*)mmap(nullptr,n,size?PROT_READ|PROT_WRITE:PROT_READ,MAP_SHARED,fd,0);
        close(fd);
        if(data==MAP_FAILED)throw runtime_error("map");
    }
    ~Mapping(){munmap(data,n);}
};
struct Entry {uint32_t tag,len;uint64_t offset;};
#ifdef COMPACT_REPLAY_INDEX
constexpr size_t slots=1ull<<24;
#else
constexpr size_t slots=1ull<<29;
#endif
uint64_t fingerprint(const Position &p){
    return hash<string_view>{}({(const char*)p.squares,64}) ^
           (uint64_t(1+p.ep)*2+p.side)*0x9e3779b97f4a7c15ULL;
}
Entry* bucket(Entry* base,uint64_t h){return base+(h&(slots-4));}
int halfmove(const string &fen){
    istringstream in(fen);
    string token;
    int clock;
    if(!(in>>token>>token>>token>>token>>clock)||clock<0)throw runtime_error("clock");
    return clock;
}
