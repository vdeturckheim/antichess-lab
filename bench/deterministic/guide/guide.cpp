// Optional move ordering only. No UCI score establishes a game result.
#include "src/fen.hpp"
#include <cerrno>
#include <charconv>
#include <csignal>
#include <cstdio>
#include <iostream>
#include <stdexcept>
#include <string>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

using namespace std;
using namespace anti;

namespace {
class Engine {
    pid_t child = -1;
    FILE* input = nullptr;
    void sendLine(string line) {
        line.push_back('\n');
        size_t n = 0;
        while (n < line.size()) {
            auto bytes = send(fileno(input), line.data()+n, line.size()-n, MSG_NOSIGNAL);
            if (bytes < 0 && errno == EINTR) continue;
            if (bytes <= 0) throw runtime_error("UCI write failed");
            n += size_t(bytes);
        }
    }
    string readLine() {
        char buf[16384];
        if (!fgets(buf,sizeof buf,input)) throw runtime_error("UCI engine closed or timed out");
        string line(buf);
        if (!line.ends_with('\n')) throw runtime_error("overlong UCI line");
        line.pop_back();
        if (line.ends_with('\r')) line.pop_back();
        return line;
    }
public:
    explicit Engine(const char* path) {
        int fds[2];
        if (socketpair(AF_UNIX,SOCK_STREAM,0,fds)) throw runtime_error("socketpair failed");
        child=fork();
        if (!child) {
            close(fds[0]);
            if (dup2(fds[1],STDIN_FILENO)<0 || dup2(fds[1],STDOUT_FILENO)<0) _exit(126);
            close(fds[1]);
            execlp(path,path,static_cast<char*>(nullptr));
            _exit(127);
        }
        close(fds[1]);
        timeval timeout{60,0};
        if (child<0 || setsockopt(fds[0],SOL_SOCKET,SO_RCVTIMEO,&timeout,sizeof timeout)
            || !(input=fdopen(fds[0],"r"))) {
            close(fds[0]);
            if (child>0) {kill(child,SIGKILL);waitpid(child,nullptr,0);}
            throw runtime_error("cannot open UCI engine");
        }
    }
    ~Engine() {
        fclose(input);
        if (child>0) {kill(child,SIGKILL);waitpid(child,nullptr,0);}
    }
    void initialize() {
        sendLine("uci");
        bool variant=false;
        for (;;) {
            auto line=readLine();
            if (line=="uciok") break;
            if (line.starts_with("option name UCI_Variant type combo ") &&
                (line+" ").find(" var antichess ")!=string::npos) variant=true;
        }
        if (!variant) throw runtime_error("engine lacks UCI_Variant antichess");
        sendLine("setoption name UCI_Variant value antichess");
        sendLine("setoption name Threads value 1");
        sendLine("setoption name Hash value 16");
        sendLine("setoption name Use NNUE value false");
        sendLine("setoption name MultiPV value 1");
        sendLine("setoption name SyzygyProbeLimit value 0");
        sendLine("isready");
        bool active=false;
        for (;;) {
            auto line=readLine();
            if (line=="readyok") break;
            if (line.starts_with("info string variant "))
                active=line.starts_with("info string variant antichess files 8 ranks 8 ");
            if (line.starts_with("No such option")) throw runtime_error(line);
        }
        if (!active) throw runtime_error("engine did not confirm 8x8 antichess");
    }
    string hint(const string& fen,unsigned nodes) {
        sendLine("ucinewgame");
        sendLine("setoption name Clear Hash");
        sendLine("isready");
        while (readLine()!="readyok") {}
        sendLine("position fen "+fen);
        sendLine("go nodes "+to_string(nodes));
        for (;;) {
            auto line=readLine();
            if (line.starts_with("bestmove ")) {
                istringstream row(line);
                string tag,token;
                if (!(row>>tag>>token)) throw runtime_error("missing move");
                return token;
            }
        }
    }
    void finish() {
        sendLine("quit");
        int status{};
        if (waitpid(child,&status,0)!=child) throw runtime_error("UCI wait failed");
        child=-1;
        if (!WIFEXITED(status)||WEXITSTATUS(status)) throw runtime_error("UCI engine failed");
    }
};

string uci(Move m) {
    string r{char('a'+m.from%8),char('1'+m.from/8),char('a'+m.to%8),char('1'+m.to/8)};
    if(m.promotion)r+=" pnbrqk"[m.promotion];
    return r;
}

string guide(Engine& engine,const string& fen,unsigned nodes) {
    istringstream row(fen);
    string board,side,castling,ep,extra;
    int quiet,number;
    if (!(row>>board>>side>>castling>>ep>>quiet>>number) || row>>extra ||
        castling!="-" || quiet<0 || number<=0)
        throw runtime_error("expected six-field antichess FEN with no castling");
    auto p=parse(fen);
    int men[2]{};
    for (auto piece:p.squares) if(piece)++men[color(piece)];
    if (men[0]>16||men[1]>16) throw runtime_error("too many pieces");
    auto choices=legal(p);
    if (!choices.count || !men[1-p.side]) return "-";
    auto move=engine.hint(fen,nodes);
    for (int i=0;i<choices.count;++i) if(uci(choices.items[i])==move) return move;
    throw runtime_error("illegal antichess hint: "+move);
}
}

int main(int argc,char** argv)try {
    if (argc!=3) throw runtime_error("usage: guide FAIRY_STOCKFISH NODES <tasks.tsv");
    unsigned nodes{};
    string arg=argv[2];
    auto r=from_chars(arg.data(),arg.data()+arg.size(),nodes);
    if (r.ec!=errc{} || r.ptr!=arg.data()+arg.size() || !nodes)
        throw runtime_error("positive node budget required");
    Engine engine(argv[1]);
    engine.initialize();
    string line;
    while (getline(cin,line)) {
        auto tab=line.find('\t');
        if (!tab || tab==string::npos || line.find('\t',tab+1)!=string::npos ||
            line.find_first_of("\r\0",0,2)!=string::npos)
            throw runtime_error("expected key TAB fen");
        string move=guide(engine,line.substr(tab+1),nodes);
        cout<<line<<'\t'<<move<<'\n';
    }
    if (!cin.eof()||!cout.flush()) throw runtime_error("TSV read/write error");
    engine.finish();
    return 0;
}catch (const exception& e) {
    cerr<<"guide: "<<e.what()<<'\n';
    return 2;
}
