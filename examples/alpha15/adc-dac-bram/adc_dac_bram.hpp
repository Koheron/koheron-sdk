/// ADC DAC BRAM driver
///
/// (c) Koheron

#ifndef __DRIVERS_ADC_DAC_BRAM_HPP__
#define __DRIVERS_ADC_DAC_BRAM_HPP__

#include "server/runtime/syslog.hpp"
#include "server/hardware/memory_manager.hpp"
#include "boards/alpha15/drivers/clock-generator.hpp"

#include <array>
#include <atomic>
#include <mutex>
#include <tuple>
#include <cstdint>
#include <thread>
#include <chrono>

constexpr uint32_t dac_size = mem::dac_range / sizeof(uint32_t);
constexpr uint32_t adc_size = mem::adc0_range / sizeof(uint32_t);

class AdcDacBram
{
  public:
    void trigger_acquisition() {
        std::lock_guard lock(clock_cfg::sampling_mutex);
        (void)acquire();
    }

    uint32_t get_dac_size() {
        return dac_size;
    }

    uint32_t get_adc_size() {
        return adc_size;
    }

    void set_dac_data(const std::array<uint32_t, dac_size>& data) {
        hw::get_memory<mem::dac>().write_array(data);
    }

    auto get_adc(bool channel) {
        return std::get<1>(get_adc_checked(channel));
    }

    // IOs

    void set_b34_ios(uint32_t value) {
        hw::get_memory<mem::control>().write<reg::digital_outputs_b34>(value);
    }

    // Append the checked RPC to preserve the existing operation IDs.
    std::tuple<bool, std::array<uint32_t, adc_size>> get_adc_checked(bool channel) {
        std::lock_guard lock(clock_cfg::sampling_mutex);
        std::tuple<bool, std::array<uint32_t, adc_size>> result{};
        if (!acquire()) return result;
        std::get<1>(result) = channel
            ? hw::get_memory<mem::adc1>().read_array<uint32_t, adc_size>()
            : hw::get_memory<mem::adc0>().read_array<uint32_t, adc_size>();
        std::get<0>(result) = true;
        return result;
    }

 private:
    bool acquire() {
        auto& ctl = hw::get_memory<mem::control>();
        auto& sts = hw::get_memory<mem::status>();
        const auto previous = sts.read<reg::capture_complete>() & 1U;
        ctl.set_bit<reg::trig, 0>();
        (void)ctl.read<reg::trig>();
        ctl.clear_bit<reg::trig, 0>();
        (void)ctl.read<reg::trig>();

        // At 15 MS/s, waiting for the next wrap and writing 32768 samples
        // takes up to 4.37 ms. Only the last valid write toggles completion.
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
}; // class AdcDacBram

#endif // __DRIVERS_ADC_DAC_BRAM_HPP__
