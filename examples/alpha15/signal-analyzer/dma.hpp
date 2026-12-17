/// DMA driver
///
/// (c) Koheron

#ifndef __ALPHA15_SIGNAL_ANALYZER_DMA_HPP__
#define __ALPHA15_SIGNAL_ANALYZER_DMA_HPP__

#include "server/drivers/dma-s2mm.hpp"

#include <array>
#include <limits>

// https://www.xilinx.com/support/documentation/ip_documentation/axi_dma/v7_1/pg021_axi_dma.pdf
namespace Dma_regs {
    constexpr uint32_t s2mm_dmacr = 0x30;  // S2MM DMA Control register
    constexpr uint32_t s2mm_dmasr = 0x34;  // S2MM DMA Status register
    constexpr uint32_t s2mm_da = 0x48;     // S2MM Destination Address
    constexpr uint32_t s2mm_length = 0x58; // S2MM Buffer Length (Bytes)
}

class Dma
{
  public:
    Dma() : dma(hw::get_memory<mem::dma>()) {}

    void reset_dma() {
        dma.set_bit<Dma_regs::s2mm_dmacr, 2>();
    }

    void start_dma() {
        dma.set_bit<Dma_regs::s2mm_dmacr, 0>();
    }

    void set_destination_address(uint32_t address) {
        dma.write<Dma_regs::s2mm_da>(address);
    }

    void set_length(uint32_t length) {
        dma.write<Dma_regs::s2mm_length>(length);
    }

    auto& get_data() {
        // The FPGA emits TLAST after 2^20 samples at 15 MS/s.
        engine.start_transfer<mem::ram, n_pts, int32_t>();
        if (!engine.wait_for_transfer_checked(n_pts / 15e6f)) {
            // Preserve the fixed-length RPC without returning stale RAM. The
            // selector only writes 19-bit words, so this sentinel is unambiguous.
            data.fill(std::numeric_limits<int32_t>::min());
            return data;
        }
        return hw::get_memory<mem::ram>().read_array<int32_t, 1000000, 12288>();
    }

  private:
    DmaS2MM engine;
    hw::Memory<mem::dma>& dma;
    static constexpr uint32_t n_pts = 1024*1024;
    std::array<int32_t, 1000000> data;
};

#endif // __ALPHA15_SIGNAL_ANALYZER_DMA_HPP__
