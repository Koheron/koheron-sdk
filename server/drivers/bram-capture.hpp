#pragma once

#include "server/hardware/memory_manager.hpp"
#include "server/runtime/syslog.hpp"

#include <atomic>
#include <chrono>
#include <thread>

namespace bram {

// Callers hold the sampling clock lock from before the trigger through
// readout. The address counter toggles completion on its final write.
inline bool acquire() {
    auto& ctl = hw::get_memory<mem::control>();
    auto& sts = hw::get_memory<mem::status>();
    const auto previous = sts.read<reg::capture_complete>() & 1U;
    ctl.set_bit<reg::trig, 0>();
    (void)ctl.read<reg::trig>();
    ctl.clear_bit<reg::trig, 0>();
    (void)ctl.read<reg::trig>();

    // Allow both the boundary wait and one complete buffer. At
    // 15 MS/s on ALPHA15 the two intervals take up to 4.37 ms.
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::milliseconds(20);
    while ((sts.read<reg::capture_complete>() & 1U) == previous) {
        if (std::chrono::steady_clock::now() >= deadline) {
            log<ERROR>("BRAM acquisition timed out\n");
            return false;
        }
        std::this_thread::sleep_for(std::chrono::microseconds(50));
    }
    std::atomic_thread_fence(std::memory_order_seq_cst);
    return true;
}

} // namespace bram
