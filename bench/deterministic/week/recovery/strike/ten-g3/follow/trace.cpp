#include <sstream>
// Confirm that each example is actually present in this White strategy.
#define CERT_LIBRARY
#define CERT_WIDE
#include "white.inc"
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
int main(int argc,char** argv) try {
    if(argc!=3) throw std::runtime_error("trace HISTORY DAG < examples");
    const std::string root=argv[1];
    Replay history{{},{}};
    auto start=follow(root,history);
    std::ifstream file(argv[2]);
    cert::Replay proof{file};
    proof.verify(start.board,start.clock);
    size_t examples=0;
    std::string line;
    while(std::getline(std::cin,line)){
        ++examples;
        auto p=start.board;
        std::istringstream moves(line);
        std::string move;
        while(moves>>move){
            const auto& state=proof.states.at(cert::identity(p));
            if(!p.side && cert::code(state.choice)!=move)
                throw std::runtime_error("Example "+std::to_string(examples)+" uses "+move+" instead of "+cert::code(state.choice));
            auto list=legal(p);
            int i=0;
            while(i<list.count && cert::code(list.items[i])!=move) ++i;
            if(i==list.count) throw std::runtime_error("Illegal move "+move);
            p=play(p,list.items[i]);
        }
        proof.states.at(cert::identity(p));
    }
    if(!examples || !std::cin.eof()) throw std::runtime_error("Missing examples");
    std::cout<<examples<<" lines confirmed in the strategy\n";
} catch(const std::exception& e) {std::cerr<<e.what()<<'\n';return 1;}
