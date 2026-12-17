"""Measure repeatability with DAC0 → ADC0 and DAC1 → ADC1 on ALPHA250."""
import os
import time
from collections import Counter

import numpy as np
from koheron import connect

from test import AdcDacDma, N_PTS


def capture(driver):
    driver.start_dma(1)
    try:
        return driver.get_adc_data_n(1).view('<i2').astype(float)
    finally:
        driver.stop_dma()


def measure(reference, samples):
    # Compare windows across the whole record to distinguish a start offset
    # from changes in delay during acquisition.
    for start in (128, 32000, 64000, 96000, 124000):
        x = reference[start:start + 4096]
        y = samples[start:start + len(x) + 128]
        corr = np.correlate(y, x, mode='valid')
        lag = int(corr.argmax())
        scale = np.linalg.norm(x) * np.linalg.norm(y[lag:lag + len(x)])
        if not scale or corr[lag] / scale < 0.9:
            raise RuntimeError(f'Weak loopback correlation at sample {start}')
        yield lag


def main():
    rng = np.random.default_rng(14017)
    n = 2 * N_PTS
    waveform = np.repeat(rng.choice([-3500, 3500], n // 5 + 1), 5)[:n].astype('<i2')
    waveform[:128] = waveform[-128:] = 0
    reference = waveform.astype(float)
    client = connect(os.environ['HOST'], 'adc-dac-dma', restart=False)
    driver = AdcDacDma(client)
    try:
        driver.stop_dma()
        driver.set_dac_data(waveform.view('<u4'))
        unstable = []
        for channel in (0, 1):
            driver.select_adc_channel(channel)
            delays = Counter()
            for pause in (0, 0.003):
                for _ in range(150):
                    if pause:
                        time.sleep(pause)
                    lags = set(measure(reference, capture(driver)))
                    if len(lags) != 1:
                        raise RuntimeError(f'ADC{channel} delay changed within a capture')
                    delays.update(lags)
            print(f'ADC{channel} delay in samples and capture count: {dict(delays)}')
            if len(delays) != 1:
                unstable.append(channel)
        if unstable:
            raise RuntimeError(f"Delay changed between captures on ADC channels {unstable}")
    finally:
        try:
            driver.stop_dma()
            driver.set_dac_data(np.zeros(N_PTS, dtype=np.uint32))
            capture(driver)
        finally:
            client.sock.close()


if __name__ == '__main__':
    main()
