#pragma once
#include <string>
#include <unordered_map>

// Above 13 pieces the type nibbles and header no longer use the compact
// path. The accompanying occupancy still has >13 bits, so the local ID
// cannot alias a small position or an orbit. No ID is stored on disk.
inline uint64_t largeBoardId(const anti::Board& b) {
    static std::unordered_map<std::string,uint64_t> records;
    static_assert(sizeof(anti::Board)==9*sizeof(anti::Bits)+2*sizeof(int));
    std::string key(reinterpret_cast<const char*>(&b),sizeof b);
    return records.try_emplace(std::move(key),records.size()).first->second;
}
