"""Check both ALPHA15 loopbacks with adc-dac-dma already running."""
import os
import time

import numpy as np
from koheron import KoheronClient
from adc_dac_dma import AdcDacDma

# Each 128 KiB upload chunk plays 65536 DAC samples at 240 MS/s.
# At 15 MS/s that gives 4096 ADC samples. Inspect the middle half to
# allow for skew between trigger and playback and for filter settling.
BINS = np.array([41, 137])
N = 2048


def capture(driver, channel, operation):
    driver.select_adc_channel(channel)
    driver.set_operation(operation)
    return driver.capture()


def test_loopback(driver):
    for channel in (0, 1):
        driver.range_select(channel, 0)
    time.sleep(0.1)
    # Use a reproducible pattern to catch reordered or repeated chunks.
    sequence = np.random.default_rng(15).choice(BINS, size=128)
    t = np.arange(65536) / (16 * N)
    driver.dac[:] = (0.15 * np.sin(2 * np.pi * sequence[:, None] * t)).ravel()
    driver.set_dac()
    for channel, operation, label in ((0, 0, 'ADC0'), (1, 0, 'ADC1'),
                                      (3, 0, 'difference'), (3, 1, 'sum')):
        samples = capture(driver, channel, operation)
        if samples.size != 4194304 or not np.isfinite(samples).all():
            raise RuntimeError(f'{label}: incomplete or invalid capture')
        if np.max(np.abs(samples[:256])) >= 65536:
            raise RuntimeError(f'{label}: unexpected startup samples {samples[:12]}')
        segments = samples[:128 * 4096].reshape(128, 4096)[:, 1024:3072]
        spectrum = np.abs(np.fft.rfft(segments - segments.mean(axis=1, keepdims=True)))
        vpp = spectrum[np.arange(128), sequence] * (4 * 2.048 / (N * 2**18))
        print(f'{label}: {vpp.min():.4f} to {vpp.max():.4f} Vpp')
        if label == 'difference':
            if vpp.max() > 0.05:
                raise RuntimeError('Expected cancellation with matching loopbacks')
        else:
            np.testing.assert_array_equal(spectrum.argmax(axis=1), sequence)
            expected = 0.576 if label == 'sum' else 0.288
            np.testing.assert_allclose(vpp, expected, rtol=0.15)


if __name__ == '__main__':
    client = KoheronClient(os.environ['HOST'], timeout=10)
    driver = AdcDacDma(client)
    try:
        driver.stop_dma()
        test_loopback(driver)
    finally:
        driver.stop_dma()
        driver.set_dac_data(np.zeros(driver.capacity_words, dtype=np.uint32))
        driver.select_adc_channel(0)
        driver.set_operation(0)
        client.sock.close()
