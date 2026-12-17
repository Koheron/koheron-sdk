/// ADC DAC BRAM driver
///
/// (c) Koheron

#ifndef __DRIVERS_ADC_DAC_BRAM_HPP__
#define __DRIVERS_ADC_DAC_BRAM_HPP__

#include "server/drivers/bram-capture.hpp"
#include "server/hardware/memory_manager.hpp"
#include "boards/alpha15/drivers/clock-generator.hpp"

#include <array>
#include <mutex>
#include <tuple>
#include <cstdint>

constexpr uint32_t dac_size = mem::dac_range / sizeof(uint32_t);
constexpr uint32_t adc_size = mem::adc0_range / sizeof(uint32_t);

class AdcDacBram
{
  public:
    void trigger_acquisition() {
        std::lock_guard lock(clock_cfg::sampling_mutex);
        (void)bram::acquire();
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
        if (!bram::acquire()) return result;
        std::get<1>(result) = channel
            ? hw::get_memory<mem::adc1>().read_array<uint32_t, adc_size>()
            : hw::get_memory<mem::adc0>().read_array<uint32_t, adc_size>();
        std::get<0>(result) = true;
        return result;
    }
}; // class AdcDacBram

#endif // __DRIVERS_ADC_DAC_BRAM_HPP__
