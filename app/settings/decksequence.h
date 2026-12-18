#pragma once
#include <bitset>
#include <cstdint>
namespace Deck {
// One writer per video session. Count each received sequence once, allowing
// late packets to close holes within the last 1024 sequence numbers.
struct Sequence {
    uint64_t expected = 0, received = 0, reordered = 0;
    uint16_t high = 0;
    std::bitset<1024> seen;
    void observe(uint16_t seq) {
        const uint16_t forward = seq - high;
        if (!expected || (forward && forward < 32768)) {
            if (forward >= seen.size()) seen.reset();
            else for (unsigned i = 1; i <= forward; ++i) seen.reset((high+i) % seen.size());
            expected += expected ? forward : 1;
            high = seq;
        } else {
            const uint16_t age = high - seq;
            if (age >= seen.size() || age >= expected || seen[seq % seen.size()]) return;
            reordered++;
        }
        seen.set(seq % seen.size());
        received++;
    }
};
}
