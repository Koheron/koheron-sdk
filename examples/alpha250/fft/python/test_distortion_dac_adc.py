#!/usr/bin/env python3

'''
Measure the harmonic distortion (HD2 and HD3) of the DAC and ADC combined.
Connect DAC0 to ADC0 to perform the measurement.
'''

import matplotlib.pyplot as plt
import numpy as np

from sweeps import measurement


with measurement() as sweep:
    bins = sweep.bins(np.linspace(0.1e6, 40e6, 500), harmonic=3)
    freqs = bins * sweep.df
    hd2, hd3 = sweep.distortion(bins)

fig = plt.figure(figsize=(6,6))
ax = fig.add_subplot(111)

ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Harmonic distortion (dB)')
ax.semilogx(freqs*1e-6, hd2, label='HD2')
ax.semilogx(freqs*1e-6, hd3, label='HD3')
ax.set_xlim([freqs[0] * 1e-6, freqs[-1] * 1e-6])
ax.legend(loc=2)

plt.show()

np.save('alpha250_dac_distortion.npy', (freqs, hd2, hd3))
