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
