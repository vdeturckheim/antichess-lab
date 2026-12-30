#pragma once
#include <fstream>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

// Lines are full, exact prefix histories. Keep the supplied order, including
// legal transpositions. Each history must be checked before merging boards.
static std::vector<std::string> policyRoots(const char* path) {
    std::ifstream file(path);
    std::string key;
    std::vector<std::string> roots;
    std::set<std::string> seen;
    while (std::getline(file, key)) {
        if (key.empty() || key[0] != 'x' ||
            key.find_first_not_of("abcdefgh12345678kqnrb", 1) != std::string::npos ||
            !seen.insert(key).second)
            throw std::runtime_error("bad or duplicate policy root");
        roots.push_back(key);
    }
    if (roots.empty() || file.bad() || !file.eof())
        throw std::runtime_error("empty or unreadable policy roots");
    return roots;
}
