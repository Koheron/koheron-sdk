#!/usr/bin/env python3

'''
Measure the harmonic distortion (HD2 and HD3) of the ADC only
A series of Minicircuits PLP low-pass filters are used to reject the DAC harmonics
'''

import matplotlib.pyplot as plt
import numpy as np

from sweeps import measurement


with measurement() as sweep:
    bins = sweep.bins(np.array([5., 10.7, 21.4, 30., 40.]) * 1e6, harmonic=3)
    freqs = bins * sweep.df
    hd2, hd3 = sweep.distortion(bins, filtered=True)

fig = plt.figure(figsize=(6,6))
ax = fig.add_subplot(111)

ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Harmonic distortion (dB)')
ax.plot(freqs*1e-6, hd2, label='HD2')
ax.plot(freqs*1e-6, hd3, label='HD3')
ax.set_xlim([0, 40])
ax.legend(loc=2)

plt.show()
