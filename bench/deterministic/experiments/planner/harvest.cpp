// Select a small proof book from a graph snapshot. Read only the trusted
// lane directory. Snapshot filenames are never used as filesystem paths.
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include <filesystem>
#include <map>
#include <set>

namespace {
namespace fs = std::filesystem;
using namespace std;
string_view field(string_view& row) {
    auto end = row.find('\t');
    if (end == row.npos) throw runtime_error("incomplete row");
    auto value = row.substr(0, end);
    row.remove_prefix(end + 1);
    return value;
}
struct Candidate { string fen; bool win; bool joined; string proof; };
}

int main(int argc, char **argv) try {
    if (argc != 4) throw runtime_error("usage: harvest lane snapshot positions.tsv");
    const fs::path lane(argv[1]);
    ifstream targets(argv[3]), graph(argv[2]);
    string row;
    unordered_set<string> wanted;
    while (getline(targets,row)) {
        string_view tail(row);
        auto key = field(tail);
        Replay r{{},{}};
        auto s = follow(key,r);
        string position = fen(s.board,s.clock,s.fullmove);
        if (position != tail) throw runtime_error("bad target");
        wanted.emplace(position);
    }
    if (!targets.eof() || targets.bad() || wanted.empty()) throw runtime_error("positions input");
    map<string,Candidate,less<>> selected;
    size_t direct = 0;
    while (getline(graph,row)) {
        string_view tail(row);
        auto key = field(tail), sign = field(tail);
        if (sign == "0") continue;
        field(tail); field(tail); field(tail);
        auto filename = field(tail);
        if (!wanted.contains(string(tail))) continue;
        if (key.empty() || key.size()>216 || key[0]!='x' ||
            key.substr(1).find_first_not_of("abcdefgh12345678nrqk") != key.npos ||
            (sign!="1" && sign!="-1")) throw runtime_error("invalid status");
        bool joined=filename.ends_with("trees-joined/"+string(key)+".json");
        if (!joined && !filename.ends_with("trees/certificates.tsv#"+string(key)))
            throw runtime_error("unrecognized record");
        if (!selected.emplace(string(key),Candidate{string(tail),sign=="1",joined,{}}).second)
            throw runtime_error("duplicate graph key");
        direct+=!joined;
    }
    if (!graph.eof() || graph.bad()) throw runtime_error("graph input");
    if (direct) {
        // Only scan the initial, complete lines of an append-only journal.
        // Keep the last complete replacement per selected key.
        ifstream journal(lane/"trees/certificates.tsv",ios::binary|ios::ate);
        auto end=journal.tellg();
        if (end<0 || !journal.seekg(0)) throw runtime_error("journal input");
        while (journal.tellg()<end && getline(journal,row)) {
            if (journal.eof() || journal.tellg()>end) break;
            string_view tail(row);
            auto key=field(tail);
            auto it=selected.find(key);
            if (it!=selected.end() && !it->second.joined) it->second.proof=tail;
        }
        if (journal.bad() || (journal.fail() && !journal.eof())) throw runtime_error("journal read");
    }
    size_t nodes=0, count=0, rejected=0;
    for (auto& [key,c] : selected) {
        if (c.joined) {
            ifstream tree(lane/"trees-joined"/(key+".json"));
            if (!getline(tree,c.proof) || tree.peek()!=EOF || tree.bad()) { ++rejected;continue; }
        }
        if (c.proof.empty()) { ++rejected;continue; }
        try {
            Replay r{c.proof,{}};
            auto s=follow(key,r);
            if (fen(s.board,s.clock,s.fullmove)!=c.fen) throw runtime_error("status FEN mismatch");
            if (r.check(s.board,s.clock)!=c.win || !r.json.empty()) throw runtime_error("proof mismatch");
            nodes+=r.nodes;
        } catch (const runtime_error& e) {
            cerr<<"skipped "<<key<<' '<<e.what()<<'\n';
            ++rejected;
            continue;
        }
        cout<<key<<'\t'<<c.proof<<'\n';
        ++count;
    }
    cerr<<"selected "<<selected.size()<<" direct "<<direct<<" checked "<<count
        <<" nodes "<<nodes<<" rejected "<<rejected<<'\n';
    return cout.flush()?0:1;
} catch (const exception& e) {
    cerr<<e.what()<<'\n';return 2;
}
