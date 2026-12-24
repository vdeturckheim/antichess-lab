#pragma once
#include "antichess.hpp"
#include <algorithm>
#include <chrono>
#include <iostream>
#include <vector>

namespace anti {
enum Outcome { Unknown, Win, Loss };
struct Node {
    Position position;
    Move incoming{};
    size_t first = 0;
    int children = 0;
    Outcome outcome = Unknown;
    bool expanded = false;
};
using Generator = std::vector<Moves>(*)(const std::vector<Position>&);

inline void certificate(const std::vector<Node>& nodes, size_t index, std::ostream& out) {
    const auto& node = nodes[index];
    out << "{\"outcome\":\"" << (node.outcome == Win ? "win" : "loss") << "\",\"children\":[";
    bool first = true;
    for (int i = 0; i < node.children; ++i) {
        size_t child = node.first + i;
        const auto& next = nodes[child];
        if (node.outcome == Win && next.outcome != Loss) continue;
        if (!first) out << ",";
        first = false;
        auto move = next.incoming;
        out << "{\"move\":\"" << char('a'+move.from%8) << char('1'+move.from/8)
            << char('a'+move.to%8) << char('1'+move.to/8);
        if (move.promotion) out << " pnbrqk"[move.promotion];
        out << "\",\"proof\":";
        certificate(nodes, child, out);
        out << "}";
        if (node.outcome == Win) break;
    }
    out << "]}";
}
inline void propagate(std::vector<Node>& nodes) {
    for (size_t index = nodes.size(); index-- > 0;) {
        auto& node = nodes[index];
        if (!node.expanded || node.outcome != Unknown) continue;
        bool all_win = true;
        for (int i = 0; i < node.children; ++i) {
            auto outcome = nodes[node.first+i].outcome;
            if (outcome == Loss) { node.outcome = Win; break; }
            if (outcome != Win) all_win = false;
        }
        if (node.outcome == Unknown && all_win) node.outcome = Loss;
    }
}
inline void prove(Position root, size_t budget, Generator generate) {
    auto start = std::chrono::steady_clock::now();
    std::vector<Node> nodes{{root}};
    size_t expanded = 0, cursor = 0;
    constexpr size_t batch_size = 4096;
    while (cursor < nodes.size() && nodes[0].outcome == Unknown && nodes.size() < budget) {
        size_t end = std::min(cursor + batch_size, nodes.size());
        std::vector<Position> positions;
        for (size_t i = cursor; i < end; ++i) positions.push_back(nodes[i].position);
        auto moves = generate(positions);
        for (size_t i = cursor; i < end; ++i) {
            auto& list = moves[i-cursor];
            auto p = nodes[i].position;
            bool own = false, opponent = false;
            for (auto piece : p.squares) {
                if (!piece) continue;
                if (color(piece) == p.side) own = true;
                else opponent = true;
            }
            if (!own || !list.count || !opponent) {
                nodes[i].outcome = (!own || !list.count) ? Win : Loss;
                nodes[i].expanded = true;
            } else if (nodes.size() + list.count <= budget) {
                nodes[i].first = nodes.size();
                nodes[i].children = list.count;
                nodes[i].expanded = true;
                for (int j = 0; j < list.count; ++j)
                    nodes.push_back({play(p, list.items[j]), list.items[j]});
            }
            ++expanded;
        }
        cursor = end;
        propagate(nodes);
    }
    std::cerr << "expanded=" << expanded << " stored=" << nodes.size()
              << " seconds=" << std::chrono::duration<double>(std::chrono::steady_clock::now()-start).count() << "\n";
    if (nodes[0].outcome == Unknown) std::cout << "{\"outcome\":\"unknown\"}\n";
    else { certificate(nodes, 0, std::cout); std::cout << "\n"; }
}
}
