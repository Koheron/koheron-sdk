"""Verify the first ADC capture after each ALPHA15 BRAM waveform replacement."""
import os
import time

import numpy as np
from koheron import KoheronClient
from adc_dac_bram import AdcDacBram


def validate(driver, repeats=120):
    if not driver.checked_capture:
        raise RuntimeError('Deploy ALPHA15 adc-dac-bram 0.2.0 or later first')
    # The DAC runs at 16 times the ADC rate. Each 2048-sample slice
    # spans one 32768-sample DAC waveform, with integer tone bins.
    bins = (41, 137)
    t = np.arange(driver.dac_size) / driver.dac_size
    tones = [0.15 * np.sin(2 * np.pi * k * t) for k in bins]
    try:
        for index, span in enumerate((2.048, 8.192)):
            for channel in (0, 1):
                driver.range_select(channel, index)
            time.sleep(0.1)
            for channel in (0, 1):
                amplitudes = []
                for i in range(repeats):
                    select = i % 2
                    driver.dac[channel] = tones[select]
                    driver.dac[1 - channel] = tones[1 - select]
                    driver.set_dac()
                    driver.get_adc(channel)
                    blocks = driver.adc[channel].reshape(-1, 2048)
                    spectrum = np.abs(np.fft.rfft(blocks, axis=1))
                    spectrum[:, 0] = 0
                    peak = bins[select]
                    np.testing.assert_array_equal(spectrum.argmax(axis=1), peak)
                    vpp = spectrum[:, peak] * (4 * span / (2048 * 2**18))
                    np.testing.assert_allclose(vpp, 0.287, rtol=0.05)
                    amplitudes.extend(vpp)
                print(f'ADC{channel} {span} V: {repeats} captures, '
                      f'{min(amplitudes):.4f} to {max(amplitudes):.4f} Vpp')
    finally:
        driver.dac.fill(0)
        driver.set_dac()
        for channel in (0, 1):
            driver.range_select(channel, 0)


if __name__ == '__main__':
    client = KoheronClient(os.environ['HOST'], timeout=10)
    try:
        validate(AdcDacBram(client))
    finally:
        client.sock.close()
