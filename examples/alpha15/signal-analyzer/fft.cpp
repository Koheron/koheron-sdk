#include "./fft.hpp"

#include "server/runtime/syslog.hpp"
#include "server/runtime/driver_manager.hpp"
#include "boards/alpha15/drivers/clock-generator.hpp"
#include "boards/alpha15/drivers/ltc2387.hpp"

#include <chrono>
#include <cmath>
#include <limits>
#include <scicpp/core.hpp>
#include <scicpp/signal.hpp>

namespace sci = scicpp;
namespace win = scicpp::signal::windows;

FFT::FFT()
: ctl(hw::get_memory<mem::control>())
{
    fs_adc = rt::get_driver<ClockGenerator>().get_adc_sampling_freq()[0];
    set_offsets(0, 0);
    select_adc_channel(0);
    set_operation(0);
    set_scale_sch(0);
    set_fft_window(1);
    start_psd_acquisition();
}

void FFT::set_offsets(uint32_t off0, uint32_t off1) {
    ctl.write<reg::channel_offset0>(off0);
    ctl.write<reg::channel_offset1>(off1);
}

void FFT::select_adc_channel(uint32_t channel) {
    std::lock_guard lock(mutex);
    logf("FFT: Select channel {}\n", channel);

    if (channel == 0) {
        ctl.clear_bit<reg::channel_select, 0>();
        ctl.set_bit<reg::channel_select, 1>();
    } else if (channel == 1) {
        ctl.set_bit<reg::channel_select, 0>();
        ctl.clear_bit<reg::channel_select, 1>();
    } else if (channel == 2) { // Diff or sum of channels
        ctl.clear_bit<reg::channel_select, 0>();
        ctl.clear_bit<reg::channel_select, 1>();
    } else {
        log<ERROR>("FFT: Invalid input channel");
        return;
    }

    input_channel = channel;
}

void FFT::set_operation(uint32_t operation) {
    std::lock_guard lock(mutex);
    // operation:
    // 0 : Substration
    // 1 : Addition

    logf("FFT: Select operation {}\n", operation);

    operation == 0 ? ctl.clear_bit<reg::channel_select, 2>()
                   : ctl.set_bit<reg::channel_select, 2>();
    input_operation = operation;
}

void FFT::set_scale_sch(uint32_t scale_sch) {
    // LSB at 1 for forward FFT
    hw::get_memory<mem::ps_control>().write<reg::ctl_fft>(1 + (scale_sch << 1));
}

void FFT::set_fft_window(uint32_t window_id) {
    std::lock_guard lock(mutex);
    switch (window_id) {
      case 0:
        set_window(win::boxcar<double, prm::fft_size>());
        break;
      case 1:
        set_window(win::hann<double, prm::fft_size>());
        break;
      case 2:
        set_window(win::flattop<double, prm::fft_size>());
        break;
      case 3:
        set_window(win::blackmanharris<double, prm::fft_size>());
        break;
      default:
        log<ERROR>("FFT: Invalid window index\n");
        return;
    }

    window_index = window_id;
}

// Return the PSD in V^2/Hz
std::array<float, prm::fft_size/2> FFT::read_psd() {
    std::lock_guard<std::mutex> lock(mutex);
    return psd_buffer;
}

uint32_t FFT::restart_acquisition() {
    std::lock_guard lock(mutex);
    psd_buffer.fill(std::numeric_limits<float>::quiet_NaN());
    // The next accumulator wrap may include samples from before the edit.
    skip_cycles = 1;
    return publication.restart();
}

double FFT::input_voltage_range() {
    std::lock_guard lock(mutex);
    // TODO Use calibration from EEPROM

    if (input_range() == 0) {
        return 2.048;
    } else {
        return 8.192;
    }
}

uint32_t FFT::input_range() {
    auto& ltc2387 = rt::get_driver<Ltc2387>();

    if (input_channel <= 1) { // Channel 0 or 1
        return ltc2387.input_range(input_channel);
    } else { // Channel 0 - 1 or 0 + 1
        const auto rg0 = ltc2387.input_range(0);
        const auto rg1 = ltc2387.input_range(1);

        if (rg0 != rg1) {
            log<WARNING>("FFT: Ch0 and Ch1 have different input ranges\n");
        }

        return rg0;
    }
}

// Factor to convert PSD raw data into V^2/Hz
float FFT::calibration() {
    const double vrange = (input_range() == 0 ? 2.048 : 8.192) / (2 << 21);
    return vrange * vrange / prm::n_cycles / fs_adc / W2;
}

void FFT::set_window(const std::array<double, prm::fft_size> &window) {
    hw::get_memory<mem::demod>().write_array(sci::map([](auto w){
        return uint32_t(((int32_t(32768 * w) + 32768) % 65536) + 32768);
    }, window));

    S1 = win::s1(window);
    S2 = win::s2(window);
    ENBW = win::enbw(window);

    W1 = S1 / prm::fft_size / prm::fft_size;
    W2 = S2 / prm::fft_size;
}

uint32_t FFT::get_cycle_index() {
    return hw::get_memory<mem::ps_status>().read<reg::cycle_index>();
}

void FFT::start_psd_acquisition() {
    if (! psd_acquisition_started) {
        psd_buffer.fill(0);
        psd_thread = std::thread{&FFT::psd_acquisition_thread, this};
        psd_thread.detach();
    }
}

void FFT::psd_acquisition_thread() {
    using namespace std::chrono_literals;

    psd_acquisition_started = true;

    while (psd_acquisition_started) {
        uint32_t cycle_index = get_cycle_index();
        uint32_t previous_cycle_index = cycle_index;

        // Wait for data
        while (cycle_index >= previous_cycle_index) {
            const auto acq_period = std::chrono::nanoseconds(int32_t(std::ceil(1E9 / fs_adc))); // 1/15 MHz = 66.7 ns
            const auto sleep_time = (prm::n_cycles - cycle_index) * prm::fft_size * acq_period;

            if (sleep_time > 1ms) {
                std::this_thread::sleep_for(sleep_time);
            }

            previous_cycle_index = cycle_index;
            cycle_index = get_cycle_index();
        }

        {
            using namespace sci::operators;

            std::lock_guard<std::mutex> lock(mutex);
            if (skip_cycles) {
                --skip_cycles;
            } else {
                const auto calib = calibration();
                auto& psd_map = hw::get_memory<mem::psd>();
                psd_buffer = calib * psd_map.read_array<float, prm::fft_size/2, 0>();
                publication.publish(psd_buffer);
            }
        }

        acq_cycle_index = get_cycle_index();
    }
}
