#!/usr/bin/env python3

'''
Measure the crosstalk between ADC0 and ADC1
'''

import matplotlib.pyplot as plt
import numpy as np

from sweeps import measurement


with measurement() as sweep:
    bins = sweep.bins(np.linspace(0.1e6, 120e6, 100))
    freqs = bins * sweep.df
    levels = []
    for ch in range(2):
        input(f"Connect DAC0 to ADC{ch} and terminate ADC{1 - ch}")
        levels.append(sweep.crosstalk(0, ch, bins))

fig, ax = plt.subplots(figsize=(6, 6))
ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Crosstalk (dB)')
for ch in range(2):
    ax.plot(freqs * 1e-6, levels[ch], label=f'ADC{ch} to ADC{1 - ch}')
ax.legend(loc=2)
np.save('alpha250_adc_crosstalk.npy', np.vstack((freqs, levels)))
plt.show()
