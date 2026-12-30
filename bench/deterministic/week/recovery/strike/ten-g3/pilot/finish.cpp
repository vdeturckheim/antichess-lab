// Build a single proposed winning stream. The replay tools run
// separately and have no tablebase dependency.
#ifdef PILOT_PACKED
#include "stable.hpp"
#endif
#define PILOT_DEFER
#include "guide.inc"
#include "limits.hpp"

namespace {
// Recreate only hints using the previous legal traversal. A newly filled
// hole may contain a transposition into a later sibling, so a cursor into
// the old stream cannot be used while writing the new stream.
int recover(Search &s, const Board &b, istream &in, bool prefix,
            unsigned depth=0, bool replace=false, bool donor=false) {
    if (prefix && in.peek()==EOF) return 0;
    require(depth<=512);
    auto key=identify(b);
    auto [it,fresh]=s.marked.emplace(key,false);
    // During recovery 0 means active, 1 + q represents the worst
    // non-resetting suffix. Reserve q=254 for a deferred decision.
    if (!fresh) {require(it->second);return int(it->second)-1;}
    int quiet=0;
    bool risk=false;
    bool fixed=false;
    auto followMove=[&](Move m){
        // Always consume the child, even after another reply found a hole.
        int child=recover(s,b.after(m),in,prefix,depth+1,replace,donor);
        risk |= (child&256)!=0;
        child &= 255;
        bool reset=(b.pieces[Pawn]&bit(m.from)) || (b.side[b.turn^1]&bit(m.to));
        quiet=max(quiet,reset?1:child==254?254:min(253,child+1));
    };
    MoveBuffer<MaxMoves> list;
    expand(b,tables,list);
    if (list.count<=0) {
        require((list.count==0)==(b.turn==s.side));
    } else if (b.turn==s.side) {
        string text;
        require(bool(getline(in,text)) && !in.eof());
        if (text!="?") {
            auto end=list.moves+list.count;
            auto m=find_if(list.moves,end,[&](Move choice){return uci(choice)==text;});
            require(m!=end);
            auto [entry,inserted]=s.prescribed.emplace(key,*m);
            if(replace)entry->second=*m;
            else if(!donor) require(inserted || uci(entry->second)==text);
            followMove(*m);
            // Do not rewrite the initial pilot. Only reconsider choices
            // contributed by the previous completion pass.
            fixed=!inserted;
        }else {require(!replace && !donor);quiet=254;fixed=s.prescribed.find(key)!=s.prescribed.end();}
    } else {
        sort(list.moves,list.moves+list.count,[](Move a,Move b){return uci(a)<uci(b);});
        for(int i=0;i<list.count;++i)followMove(list.moves[i]);
    }
    // Another root can donate choices, never a result, clock or risk flag.
    // Traverse its own choices even when the current plan takes precedence.
    if(donor){s.marked.at(key)=1;return 0;}
    // Risk crosses captures and pawn moves. Their clock resets, but
    // they can still lead to a later sequence with no safe reset.
    if(s.graftLimit){
        risk |= quiet>s.graftLimit;
        if(risk)s.repairOrder.push_back({b,fixed});
    }else if(quiet>99 && quiet!=254)risk=true;
    int metric=quiet+(risk?256:0);
    s.marked.at(key)=static_cast<unsigned short>(metric+1);
    if(quiet!=254)s.maxQuiet=max(s.maxQuiet,quiet);
    if(s.rerank && s.quietLimit!=254 && risk)s.unsafe.emplace(key,true);
    if(s.rerank && !fixed && (quiet>=s.quietLimit || (risk && s.quietLimit!=254)) &&
       __builtin_popcountll(b.side[0]|b.side[1])<=6)s.affected.emplace(key,true);
    return metric;
}
void prescribe(Search &s, const string &key, State start, const char *file) {
    ifstream input(file);
    if (!input) throw runtime_error("missing candidate histories");
    string line;
    // Independently generated plans can meet on a board and propose
    // different legal moves. First-choice mode builds a candidate only.
    // A bad selection (including a cycle) cannot certify this position.
    const char *policy = getenv("PILOT_MERGE");
    const bool first = policy && string_view(policy) == "first";
    if (policy && !first) throw runtime_error("expected PILOT_MERGE=first");
    const bool graft = getenv("PILOT_GRAFT") != nullptr;
    size_t lines = 0, conflicts = 0;
    while (getline(input, line)) {
        require(line.starts_with(key));
        ++lines;
        auto pos = start;
        string_view suffix(line);
        suffix.remove_prefix(key.size());
        unsigned depth = 0;
        while (!suffix.empty()) {
            require(++depth <= 512);
            auto moves = pos.moves();
            auto found = find_if(moves.begin(), moves.end(), [&](Move m) {
                return suffix.starts_with(uci(m));
            });
            require(found != moves.end());
            if (pos.board.turn == s.side) {
                auto [slot, inserted] = s.prescribed.emplace(identify(pos.board), *found);
                if(graft)s.anchor.emplace(identify(pos.board),true);
                if (!inserted && uci(slot->second) != uci(*found)) {
                    if (!first) throw runtime_error("conflicting candidate choices");
                    ++conflicts;
                }
            }
            suffix.remove_prefix(uci(*found).size());
            pos = pos.after(*found);
        }
    }
    require(input.eof() && !input.bad() && lines > 0);
    if (first) cerr << "conflicting choice occurrences " << conflicts << char(10);
}
}

#ifndef PILOT_FINISH_LIBRARY
int main(int argc, char **argv) try {
    if (argc != 5)
        throw runtime_error("usage: WDL=... finish KEY PLAN BUDGET NEW_DIRECTORY");
    const string key(argv[1]);
    Audit a{{}, {}};
    State root = a.start(key);
    Search s;
    s.side = pilotSide();
    require(root.board.turn == pilotTurn(s.side));
    s.budget = number(argv[3], 1, 1000000000);
    require(getenv("WDL") && load_tables() > 0);
    prescribe(s, key, root, argv[2]);
    const filesystem::path dir(argv[4]);
    require(filesystem::create_directory(dir));
    auto then = chrono::steady_clock::now();
    s.collect = getenv("PILOT_DEFER_MISSING") != nullptr;
    if (const char* depth=getenv("PILOT_RESET_DEPTH")) {
        require(s.collect);
        s.boundLimit=number(depth,1,99);
    }
    if (const char* limit=getenv("PILOT_PATH_LIMIT")) {
        require(s.collect);
        // The first turn at or beyond this depth must be ours by ply 512.
        s.pathLimit=number(limit,1,511);
    }
    const char* saved=getenv("PILOT_RESUME_MOVES");
    const char* prefix=getenv("PILOT_RESUME_PREFIX");
    if (saved && prefix) throw runtime_error("ambiguous resume source");
    if (prefix) saved=prefix;
    Search ranks;
    if(const char* flag=getenv("PILOT_REPLAN")){
        require(string_view(flag)=="1" && s.collect && saved && !prefix);
        ranks.side=s.side;
        s.rerank=&ranks;
    }
    if(const char* flag=getenv("PILOT_REPLAN_QUIET")){
        require(s.rerank);
        s.quietLimit=number(flag,1,99);
    }
    if(const char* flag=getenv("PILOT_GRAFT")){
        require(!s.rerank && s.collect && saved && !prefix);
        s.graftLimit=number(flag,1,99);
    }
    if (saved) {
        ifstream moves(saved);
        if (!moves) throw runtime_error("failed to read unfinished proposal");
        require(moves.peek()!=EOF);
        recover(s, root.board, moves, prefix!=nullptr);
        require(moves.peek() == EOF && !moves.bad());
        cerr << "reconstructed " << s.marked.size() << " states with "
             << s.prescribed.size() << " prescribed moves\n";
        if(s.rerank)cerr<<"reopening "<<s.affected.size()<<" states, max quiet "<<s.maxQuiet<<", risky ancestors "<<s.unsafe.size()<<"\n";
        if(s.graftLimit)s.graft(root.board);
        s.marked.clear();
    }
    const char* donorKey=getenv("PILOT_DONOR_KEY");
    const char* donorMoves=getenv("PILOT_DONOR_MOVES");
    if(donorKey || donorMoves){
        if(!donorKey || !donorMoves) throw runtime_error("incomplete donor configuration");
        ifstream in(donorMoves);
        if(!in) throw runtime_error("missing donor moves");
        Audit other{{}, {}};
        auto from=other.start(donorKey);
        auto before=s.prescribed.size();
        recover(s, from.board, in, false, 0, false, true);
        require(in.peek()==EOF && !in.bad());
        cerr<<"donor states "<<s.marked.size()<<" new hints "<<s.prescribed.size()-before<<'\n';
        s.marked.clear();
    }
    s.out.open(dir / "partial");
    require(bool(s.out));
    try {
        s.write(root.board);
    } catch (const Stop &e) {
        s.out.close();
        if (s.collect && s.steps>s.budget && s.out && filesystem::file_size(dir/"partial"))
            filesystem::rename(dir/"partial",dir/"prefix");
        else filesystem::remove(dir / "partial");
        cerr << "proposal stopped on guide line " << e.line << " after " << s.steps
             << " steps\n";
        return 2;
    }
    s.out.close();
    require(bool(s.out));
    if(s.rerank)cerr<<"revised "<<s.revised<<" choices with "<<ranks.plans.size()<<" rank entries\n";
    if (s.deferred) {
        filesystem::rename(dir / "partial", dir / "unfinished");
        cerr << "deferred " << s.deferred << " steps " << s.steps << " states "
             << s.marked.size() << " choices " << s.choices << " cycles " << s.blocked << '\n';
        return 3;
    }
    filesystem::rename(dir / "partial", dir / "1.dag");
    auto us = chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now() - then);
    cout << s.steps << '\t' << s.plans.size() << '\t' << s.marked.size() << '\t'
         << s.choices << '\t' << us.count() << '\n';
    return !cout.flush();
} catch (const exception &e) {
    cerr << e.what() << '\n';
    return 1;
}
#endif
