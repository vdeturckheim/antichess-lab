// Combine White proposals by exact position. This code does not certify
// any outcome. The independent full-history replays check every result.
#define main unused_replay_cli
#include "tests/replay.cpp"
#undef main
#include <fstream>
#include <iostream>
#include <set>
#include <unordered_map>
#include <vector>

namespace {
using namespace std;
using namespace anti;
string identityOf(const Position& p) {
    static_assert(sizeof(Position)==66);
    return string(reinterpret_cast<const char*>(&p),sizeof p);
}

struct Plan {
    unordered_map<string,vector<Move>> actions;
    set<string> reached;
    unsigned conflicts=0, used=0, large=0;
    ofstream frontier;

    Position read(Position pos, string_view moves, bool collect) {
        while(!moves.empty()) {
            auto legalMoves=legal(pos);
            bool matched=false;
            for (int i=0;i<legalMoves.count;++i) {
                auto m=legalMoves.items[i];
                auto code=Replay::uci(m);
                if (!moves.starts_with(code)) continue;
                if (collect && !pos.side) {
                    auto& options=actions[identityOf(pos)];
                    auto same=[&](Move existing){return Replay::uci(existing)==code;};
                    if (!any_of(options.begin(),options.end(),same)) {
                        if (!options.empty()) ++conflicts;
                        options.push_back(m);
                    }
                }
                moves.remove_prefix(code.size());
                pos=play(pos,m);
                matched=true;
                break;
            }
            if (!matched) throw runtime_error("illegal proposal move");
        }
        return pos;
    }

    // Follow the first supplied White choice. Record all legal Black
    // moves. Removing duplicate visits saves work but does not eliminate
    // cycles. The finishing tool and replays still have to reject cycles.
    void emit(Position pos, const string& key, unsigned depth=0) {
        if (depth>512) throw runtime_error("proposal too deep");
        auto id=identityOf(pos);
        if (!reached.insert(id).second) return;
        if (!pos.side) {
            auto found=actions.find(id);
            if (found==actions.end()) {
                unsigned white=0, black=0;
                for (auto piece:pos.squares)
                    if (piece) ++(color(piece)?black:white);
                if (white && black && white+black>3 && legal(pos).count) {
                    ++large;
                    if (frontier.is_open()) frontier<<key<<'\n';
                }
                return;
            }
            Move m=found->second.front();
            auto path=key+Replay::uci(m);
            cout<<path<<'\n';
            ++used;
            emit(play(pos,m),path,depth+1);
        } else {
            auto moves=legal(pos);
            for(int i=0;i<moves.count;++i) {
                Move m=moves.items[i];
                emit(play(pos,m),key+Replay::uci(m),depth+1);
            }
        }
    }
};
}

int main(int argc,char** argv) try {
    if (argc!=2 && argc!=3)
        throw runtime_error("usage: reduce ROOT [LARGE_EXITS] <proposals >plan");
    Plan plan;
    if (argc==3) {
        plan.frontier.open(argv[2]);
        if (!plan.frontier) throw runtime_error("cannot open frontier");
    }
    string base=argv[1];
    if (base.empty() || base.front()!='x') throw runtime_error("bad root");
    auto start=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
    auto root=plan.read(start,string_view(base).substr(1),false);
    string line;
    while (cin>>line) {
        if (!line.starts_with(base)) throw runtime_error("wrong root");
        plan.read(root,string_view(line).substr(base.size()),true);
    }
    if (!cin.eof() || cin.bad() || plan.actions.empty())
        throw runtime_error("empty or unreadable proposal set");
    plan.emit(root,base);
    cerr<<"positions "<<plan.actions.size()<<" conflicts "<<plan.conflicts
        <<" choices "<<plan.used<<" large "<<plan.large<<'\n';
    if (plan.frontier.is_open() && !plan.frontier.flush()) return 1;
    return !cout.flush();
} catch (const std::exception &e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
