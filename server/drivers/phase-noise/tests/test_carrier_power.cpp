#include "server/drivers/phase-noise/phase-calibration.hpp"
#include <array>
#include <cassert>
#include <complex>
#include <numbers>

int main() {
    // Independent time-domain model of a real ADC tone and a complex DDS.
    // Use whole periods so the average includes the residual mixer image.
    constexpr int n = 1024;
    constexpr double peak = 12000.0;
    constexpr double rate = 250e6;
    for (const int bin : {1, 10, 32, 41, 160, 320, 502, 511}) {
        std::array<std::complex<double>, n> iq{};
        for (int i = 0; i < n; ++i) {
            const double angle = 2 * std::numbers::pi * bin * i / n;
            const double adc = peak * std::cos(angle + 0.3);
            const auto dds = std::polar(32768.0, angle);
            iq[i] = adc * dds / 512.0; // 33-bit product to 24 bits
        }
        // Four 16-tap moving averages with periodic history.
        for (int stage = 0; stage < 4; ++stage) {
            const auto input = iq;
            for (int i = 0; i < n; ++i) {
                iq[i] = {};
                for (int j = 0; j < 16; ++j) {
                    iq[i] += input[(n + i - j) % n] / 16.0;
                }
            }
        }
        double mean = 0;
        for (auto sample : iq) {
            mean += std::norm(sample / 256.0 / 65536.0) / n;
        }
        const double factor = phase_calibration::carrier_power_factor(rate * bin / n, rate);
        const double expected = std::pow(peak / 65536.0, 2) / 2;
        assert(std::abs(mean * factor / expected - 1) < 1e-12);
    }
}
