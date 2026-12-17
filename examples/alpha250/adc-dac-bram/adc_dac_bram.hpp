/// ADC DAC BRAM driver
///
/// (c) Koheron

#ifndef __DRIVERS_ADC_DAC_BRAM_HPP__
#define __DRIVERS_ADC_DAC_BRAM_HPP__

#include "server/hardware/memory_manager.hpp"
#include "server/drivers/bram-capture.hpp"
#include "boards/alpha250/drivers/clock-generator.hpp"

#include <cstdint>
#include <array>
#include <mutex>
#include <tuple>

class AdcDacBram
{
  public:
    static constexpr uint32_t dac_size = mem::dac_range / sizeof(uint32_t);
    static constexpr uint32_t adc_size = mem::adc_range / sizeof(uint32_t);

    void trigger_acquisition() {
        std::lock_guard clock_lock(clock_cfg::sampling_mutex);
        (void)bram::acquire();
    }

    uint32_t get_dac_size() {
        return dac_size;
    }

    uint32_t get_adc_size() {
        return adc_size;
    }

    void set_dac_data(const std::array<uint32_t, AdcDacBram::dac_size>& data) {
        hw::get_memory<mem::dac>().write_array(data);
    }

    auto get_adc() {
        return std::get<1>(get_adc_checked());
    }

    // Append the checked RPC to preserve the existing operation IDs.
    std::tuple<bool, std::array<uint32_t, adc_size>> get_adc_checked() {
        std::lock_guard lock(clock_cfg::sampling_mutex);
        std::tuple<bool, std::array<uint32_t, adc_size>> result{};
        if (!bram::acquire()) return result;
        std::get<1>(result) = hw::get_memory<mem::adc>().read_array<uint32_t, adc_size>();
        std::get<0>(result) = true;
        return result;
    }
}; // class AdcDacBram

#endif // __DRIVERS_ADC_DAC_BRAM_HPP__
