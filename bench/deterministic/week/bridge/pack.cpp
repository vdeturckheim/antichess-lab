// Compile replayable strategies from a local book or TSV stream into the
// existing mmap layout. This is a disposable search index, never a proof.
#define HARD_IMPORT_LIBRARY
#include "../../../hard-search/import.cpp"
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include "../book.hpp"

namespace {
struct Writer {
    Builder data;
    size_t limit;
    Writer(bool black,unsigned bits,size_t bound):data(bits),limit(bound) {data.black=black;}
    bool add(const std::string &k,std::string_view json) {
        Replay path{{},{}};
        const auto start=follow(k,path);
        const bool win=json.starts_with(R"({"outcome":"win")");
        require(win || json.starts_with(R"({"outcome":"loss")"));
        if (win!=(start.board.side==data.black)) return true;
        data.json=json;
        data.history=std::move(path.path);
        auto id=data.nodes.size();
        data.nodes.emplace_back();
        data.visit(start.board,id,start.clock);
        require(data.json.empty());
        ++data.files;
        return data.nodes.size()<=limit;
    }
    void load(const char *path) {
        sqlite3 *db=nullptr;
        require(sqlite3_open_v2(path,&db,SQLITE_OPEN_READONLY,nullptr)==SQLITE_OK);
        sqlite3_busy_timeout(db,10000);
        sqlite3_stmt *q=nullptr;
        // Read in the same order on fresh and checkpointed snapshots.
        require(sqlite3_prepare_v2(db,"SELECT source,proof,n FROM strategy ORDER BY board",-1,&q,nullptr)==SQLITE_OK);
        int rc=SQLITE_DONE;
        while (data.nodes.size()<=limit && (rc=sqlite3_step(q))==SQLITE_ROW) {
            const char *src=reinterpret_cast<const char *>(sqlite3_column_text(q,0));
            auto bytes=sqlite3_column_blob(q,1);
            auto size=sqlite3_column_bytes(q,1);
            auto declared=sqlite3_column_int64(q,2);
            require(src && size>0 && bytes && declared>0);
            if (declared>int64_t(limit+1-data.nodes.size()))continue;
            auto n=ZSTD_getFrameContentSize(bytes,size);
            require(n>0 && n<=256u*1024*1024);
            std::string json(n,0);
            require(ZSTD_decompress(json.data(),n,bytes,size)==n);
            add(src,json);
        }
        require(rc==SQLITE_DONE || rc==SQLITE_ROW);
        sqlite3_finalize(q);
        sqlite3_close(db);
    }
    void save(const char* output){
        Header h{data.black ? tag : whiteTag,data.bits,Id(data.nodes.size())};
        std::ofstream out(output,std::ios::binary);
        out.write(reinterpret_cast<const char *>(&h),sizeof h);
        out.write(reinterpret_cast<const char *>(data.table.data()),data.table.size()*sizeof(Entry));
        out.write(reinterpret_cast<const char *>(data.nodes.data()),data.nodes.size()*sizeof(Edge));
        out.close();
        require(bool(out));
        std::cerr<<data.files<<'\t'<<data.nodes.size()-1<<'\t'<<data.occupied<<'\n';
    }
};
}
int main(int argc,char **argv) try {
    if (argc<5)throw std::runtime_error("pack black|white BITS NODES OUTPUT [BOOK...]");
    auto color=std::string_view(argv[1]);
    unsigned bits=std::stoul(argv[2]);
    size_t n=std::stoull(argv[3]);
    require(bits>=1 && bits<=24 && n>0 && n<=64000000 && (color=="black"||color=="white"));
    Writer w(color=="black",bits,n);
    if (argc==5) {
        std::string line;
        while (std::getline(std::cin,line)) {
            auto i=line.find('\t');
            require(i!=line.npos);
            if(!w.add(line.substr(0,i),std::string_view(line).substr(i+1)))break;
        }
        require(std::cin.eof() || w.data.nodes.size()>n);
    }
    for(int i=5;i<argc && w.data.nodes.size()<=n;++i)w.load(argv[i]);
    w.save(argv[4]);
} catch(const std::exception& e) {std::cerr<<e.what()<<'\n';return 1;}
