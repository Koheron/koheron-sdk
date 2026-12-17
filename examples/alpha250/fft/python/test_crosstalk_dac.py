#!/usr/bin/env python3

'''
Measure combined DAC and ADC crosstalk with both loopbacks connected.
'''

import matplotlib.pyplot as plt
import numpy as np

from sweeps import measurement


with measurement() as sweep:
    bins = sweep.bins(np.linspace(0.1e6, 120e6, 100))
    freqs = bins * sweep.df
    input("Connect DAC0 to ADC0 and DAC1 to ADC1")
    levels = [sweep.crosstalk(ch, ch, bins) for ch in range(2)]

fig, ax = plt.subplots(figsize=(6, 6))
ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Crosstalk (dB)')
for ch in range(2):
    ax.plot(freqs * 1e-6, levels[ch], label=f'DAC{ch} leakage into ADC{1 - ch}')
ax.legend(loc=2)
np.save('alpha250_dac_crosstalk.npy', np.vstack((freqs, levels)))
plt.show()
