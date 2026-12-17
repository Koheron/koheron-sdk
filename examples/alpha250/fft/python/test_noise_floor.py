#!/usr/bin/env python3

'''
Measure the noise floor of the ADC and ADC + DAC
'''

import matplotlib.pyplot as plt
import numpy as np

from sweeps import measurement


with measurement() as sweep:
    freqs = np.arange(sweep.size) * sweep.df / 1e6
    input("Terminate ADC0 with 50 Ohm")
    lpsd1 = np.sqrt(50 * sweep.spectrum(0))
    input("Connect muted DAC0 to ADC0")
    lpsd2 = np.sqrt(50 * sweep.spectrum(0))

fig, ax = plt.subplots(figsize=(6, 6))
ax.set_xlim([0, sweep.fs / 2e6])
ax.set_ylim([0, 40])
ax.plot(freqs, lpsd1 * 1e9, label='ADC0 terminated with 50 Ohm')
ax.plot(freqs, lpsd2 * 1e9, label='ADC0 connected to muted DAC0')

ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Voltage noise density (nV/rtHz)')

ax.legend()
plt.show()

np.save('alpha250_noise_floor.npy', (freqs, lpsd1, lpsd2))
