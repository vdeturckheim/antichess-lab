// Optional storage regression. Pipe gzip -dc bench/c4root/f3.json.gz
// into this binary. It uses a private temporary SQLite DB, never pool.db.
#define ANTICHESS_COMBINE_LIBRARY
#include "../combine/combine.cpp"
#include "book.hpp"
#include <filesystem>
#include <unistd.h>

using namespace std;

static void expect(bool ok) {
    if(!ok)throw runtime_error("book regression");
}

int main() try {
    char dir[]="/tmp/antichess-book.XXXXXX";
    expect(mkdtemp(dir)!=nullptr);
    struct Cleanup {const char* path; ~Cleanup(){filesystem::remove_all(path);}} cleanup{dir};
    string file=string(dir)+"/test.db";
    const string a="xc2c4b7b5c4b5d7d6f2f3",b="xf2f3d7d6c2c4b7b5c4b5";
    string json;
    expect(bool(getline(cin,json)));
    auto p=verify(a,json),q=verify(b,json);
    expect(p.win && q.win && p.nodes==q.nodes && p.nodes==480713);
    Replay x{{},{}},y{{},{}};
    auto board=follow(a,x).board;
    expect(ledger::identity(board)==ledger::identity(follow(b,y).board));
    {
        ledger::Library old(file);
        old.save(a,board,1,p.nodes,json);
        // Reproduce the previous schema with one existing witness.
        old.exec("DROP TRIGGER strategy_preserve_v1; DROP TABLE strategy_history");
    }
    ledger::Library writer(file),reader(file);
    writer.begin();
    writer.save(b,board,1,p.nodes,json);
    expect(writer.retained==1);
    auto original=reader.find(a,board);
    expect(original && original->json==json);
    writer.commit();

    // Fault injection at the storage boundary. A poisoned preferred
    // certificate returns to the starting board after four knight moves.
    // The CLI rejects it before insertion. Here we exercise fallback.
    string cycle;
    for(string m:{"g8f6","b1c3","f6g8","c3b1"})
        cycle+="{\"outcome\":\""+string(cycle.empty() || m=="f6g8"?"win":"loss")+
               "\",\"children\":[{\"move\":\""+m+"\",\"proof\":";
    cycle+="{\"outcome\":\"win\",\"children\":[]}";
    for(int i=0;i<4;++i)cycle+="}]}";
    bool repetition=false;
    try {(void)verify(a,cycle);}
    catch(const runtime_error& e){repetition=string_view(e.what())=="repetition";}
    expect(repetition);
    writer.save(b,board,1,5,cycle);
    expect(writer.retained==2);
    writer.save(a,board,1,p.nodes,json);
    expect(writer.retained==2);
    auto first=reader.find(a,board),second=reader.find(b,board);
    expect(first && second && first->json==json && second->json==json &&
           reader.skipped==2 && reader.recovered==2);
    bool conflict=false;
    try {writer.save(a,board,-1,p.nodes,json);}
    catch(const runtime_error& e){conflict=string_view(e.what()).contains("conflicting");}
    expect(conflict);
    writer.maxBytes=json.size()-1;
    bool oversized=false;
    try {writer.save(a,board,1,p.nodes,json);}
    catch(const runtime_error& e){oversized=string_view(e.what()).contains("length limit");}
    expect(oversized);
    cout<<"PASS migration, concurrent reader, retained histories, unsafe primary, conflict and size error\n";
} catch(const exception& e) {cerr<<e.what()<<'\n';return 1;}
