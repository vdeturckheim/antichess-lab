#pragma once
#include <charconv>
#include <stdexcept>
#include <string_view>

// Reject missing arguments, negative budgets and unparsed suffixes.
inline unsigned number(std::string_view s, unsigned lo, unsigned hi) {
    unsigned value{};
    auto [end, ec] = std::from_chars(s.data(), s.data() + s.size(), value);
    if (ec != std::errc{} || end != s.data() + s.size() || value < lo || value > hi)
        throw std::runtime_error("invalid numeric argument");
    return value;
}

#include <cstdlib>

// The owner of the candidate strategy. The original interface defaults
// to White when no side is specified.
inline unsigned pilotSide() {
    const char *s = std::getenv("PILOT_SIDE");
    if (!s || std::string_view(s) == "white") return 0;
    if (std::string_view(s) == "black") return 1;
    throw std::runtime_error("expected PILOT_SIDE=white or black");
}

// A negative expected sign asks for an all-replies proof from the start.
inline unsigned pilotTurn(unsigned owner) {
    const char *s = std::getenv("PILOT_SIGN");
    if (!s || std::string_view(s) == "1") return owner;
    if (std::string_view(s) == "-1") return owner ^ 1;
    throw std::runtime_error("expected PILOT_SIGN=1 or -1");
}
