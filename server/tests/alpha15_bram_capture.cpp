#include "examples/alpha15/adc-dac-bram/adc_dac_bram.hpp"
#include <algorithm>
#include <cassert>

int main() {
    AdcDacBram driver;
    driver.trigger_acquisition();
    assert(!hw::capture.pending && hw::capture.reads == 0);

    const auto first = driver.get_adc(false);
    assert(first.front() == 2 && first.back() == 2);
    const auto [valid, second] = driver.get_adc_checked(true);
    assert(valid && second.front() == 103 && second.back() == 103);

    hw::capture.stopped = true;
    const auto [ok, failed] = driver.get_adc_checked(false);
    assert(!ok && hw::capture.reads == 2);
    assert(std::all_of(failed.begin(), failed.end(), [](auto word) { return word == 0; }));
    hw::capture.stopped = false;
    assert(driver.get_adc(true).front() == 105);
}
