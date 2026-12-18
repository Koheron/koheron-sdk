#ifndef __PHASE_NOISE_PHASE_CALIBRATION_HPP__
#define __PHASE_NOISE_PHASE_CALIBRATION_HPP__

#include <cmath>
#include <cstdint>
#include <numbers>

namespace phase_calibration {

// Convert mean |IQ / 65536|^2 to mean-square voltage in units of the
// ADC peak-to-peak range. The 16 x 16 mixer drops 9 product bits and the
// status register drops 8 more. With a 2^15 DDS peak and the 1/2 mixing
// gain, the baseband magnitude is ADC peak / 8. RMS power needs 8^2 / 2.
//
// A real tone at the LO also produces an image at twice the LO. Its power
// adds to the baseband after averaging. phase_prefilter uses four cascaded
// 16-point moving averages. Factor the normalized sum into four cosines
// to avoid a 0/0 at DC and Nyquist.
inline double carrier_power_factor(double lo_hz, double sample_rate_hz) {
    const double x = 2.0 * std::numbers::pi * lo_hz / sample_rate_hz;
    const double boxcar = std::cos(x) * std::cos(2*x) * std::cos(4*x) * std::cos(8*x);
    const double squared = boxcar * boxcar;
    const double image = squared * squared;
    return 32.0 / (1.0 + image * image);
}

// Inverse CIC DC gain. Truncation divides (R*M)^N by the next power of two.
// Call only with a valid positive rate, delay and stage count.
constexpr double cic_correction(uint32_t rate, uint32_t stages, uint32_t delay) {
    double cic_gain = 1.0;
    for (uint32_t i = 0; i < stages; ++i) {
        cic_gain *= double(rate) * double(delay);
    }

    // Normalize without integer overflow or log2 rounding at powers of two.
    while (cic_gain > 1.0) {
        cic_gain *= 0.5;
    }
    return 1.0 / cic_gain;
}

// The phase FIR's fixed-point scaling contributes another inverse gain of 4.
constexpr double filter_correction(uint32_t rate, uint32_t stages, uint32_t delay) {
    return 4.0 * cic_correction(rate, stages, delay);
}

} // namespace phase_calibration

#endif // __PHASE_NOISE_PHASE_CALIBRATION_HPP__
