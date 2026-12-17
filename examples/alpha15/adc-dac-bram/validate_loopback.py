#!/usr/bin/env python3
"""Check both ALPHA15 loopbacks, including first captures after DAC edits."""
import json
import os
from pathlib import Path
import time

import numpy as np
from koheron import KoheronClient
from adc_dac_bram import AdcDacBram

OUTPUT = Path(os.getenv('LOOPBACK_OUTPUT', 'loopback-validation'))
REPEATS = int(os.getenv('LOOPBACK_REPEATS', '20'))
MAX_RESIDUAL_CODES = 200
# The DAC runs at 16 times the ADC rate. Each 2048-sample ADC slice
# spans one 32768-sample DAC waveform, with integer tone bins.
BINS = (3, 7, 13, 23, 41, 61, 83, 103, 137, 191, 307, 409)


def validate(driver):
    if not driver.checked_capture:
        raise RuntimeError('Deploy ALPHA15 adc-dac-bram 0.2.0 or later first')
    if REPEATS < 1:
        raise ValueError('LOOPBACK_REPEATS must be positive')
    OUTPUT.mkdir(exist_ok=True, parents=True)
    results = []
    t = np.arange(driver.dac_size) / driver.dac_size
    samples = np.arange(driver.adc_size) / 2048
    try:
        for index, span in enumerate((2.048, 8.192)):
            for channel in (0, 1):
                driver.range_select(channel, index)
            time.sleep(0.1)
            for channel in (0, 1):
                for k in BINS:
                    # Use a distinct tone on the other input to catch routing errors.
                    driver.dac[channel] = 0.15 * np.sin(2 * np.pi * k * t)
                    driver.dac[1 - channel] = 0.15 * np.sin(2 * np.pi * (k + 7) * t)
                    basis = np.exp(2j * np.pi * k * samples)
                    driver.set_dac()
                    for repeat in range(REPEATS):
                        driver.get_adc(channel)
                        adc = driver.adc[channel]
                        spectrum = np.abs(np.fft.rfft(adc.reshape(-1, 2048), axis=1))
                        spectrum[:, 0] = 0
                        vpp = spectrum[:, k] * (4 * span / (2048 * 2**18))
                        # Coherent tone, so projection onto the known bin and DC
                        # is the least-squares fit for the entire capture.
                        fit = 2 * (basis * np.mean(adc * basis.conj())).real
                        residual = adc - adc.mean() - fit
                        outliers = int(np.count_nonzero(abs(residual) > MAX_RESIDUAL_CODES))
                        results.append(dict(sample_rate_hz=15e6, channel=channel,
                            range_vpp=span, frequency_hz=k * 15e6 / 2048, repeat=repeat,
                            samples=int(adc.size), max_residual_codes=float(abs(residual).max()),
                            outliers=outliers))
                        if repeat == 0 or outliers:
                            np.save(OUTPUT / f'{span}V-{k}-adc{channel}-{repeat}.npy', adc)
                        np.testing.assert_array_equal(spectrum.argmax(axis=1), k)
                        np.testing.assert_allclose(vpp, 0.287, rtol=0.05)
                print(f'ADC{channel} {span} V: {len(BINS) * REPEATS} captures', flush=True)
    finally:
        driver.dac.fill(0)
        driver.set_dac()
        for channel in (0, 1):
            driver.range_select(channel, 0)
        (OUTPUT / 'results.json').write_text(json.dumps(results, indent=2) + '\n')
    total = sum(r['outliers'] for r in results)
    print(f'{sum(r["samples"] for r in results):,} samples; {total} residual outliers')
    if total:
        raise RuntimeError(f'Residual exceeded {MAX_RESIDUAL_CODES} codes; inspect saved captures')


if __name__ == '__main__':
    client = KoheronClient(os.environ['HOST'], timeout=10)
    try:
        validate(AdcDacBram(client))
    finally:
        client.sock.close()
