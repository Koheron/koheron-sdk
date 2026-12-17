"""Loopback measurements for the ALPHA250 FFT instrument."""
from contextlib import contextmanager
import os
from pathlib import Path
import sys
import time

import numpy as np
from koheron import connect
from fft import FFT

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'phase-modulator'))
from phase_modulator import PhaseModulator


@contextmanager
def measurement():
    client = connect(os.getenv('HOST', '192.168.1.100'), 'fft', restart=False)
    try:
        fft = FFT(client)
        generator = PhaseModulator(client)
        settings = [generator.settings(i) for i in range(2)]
        if any(s['output_enabled'] for s in settings):
            raise RuntimeError('Mute both DACs before starting a loopback measurement')
        _, _, fs, channel, _, _, window, _ = fft.get_control_parameters()
        try:
            fft.set_fft_window(0)
            yield Sweep(fft, generator, fs)
        finally:
            for saved in settings:
                generator.configure(**saved)
            fft.set_input_channel(channel)
            fft.set_fft_window(window)
            # Both setters are one-way RPCs. Wait for the server to process
            # them before another client starts the next measurement.
            restored = fft.get_control_parameters()
            if (restored[3], restored[6]) != (channel, window):
                raise RuntimeError('FFT input or window was not restored')
    finally:
        client.sock.close()


class Sweep:
    def __init__(self, fft, generator, fs):
        self.fft = fft
        self.generator = generator
        self.fs = fs
        self.df = fs / fft.n_pts
        self.size = fft.n_pts // 2
        self.frame_duration = fft.get_number_averages() / self.df

    def bins(self, frequencies, harmonic=1):
        # The one-sided spectrum excludes Nyquist. Round once, then use
        # integer indices for both the stimulus and every harmonic.
        bins = np.rint(np.asarray(frequencies) / self.df).astype(int)
        return bins[(bins > 0) & (harmonic * bins < self.size)]

    def spectrum(self, adc):
        self.fft.set_input_channel(adc)
        # Allow for a partial accumulation, a full new frame and server polling.
        time.sleep(4 * self.frame_duration)
        if self.fft.get_fs() != self.fs:
            raise RuntimeError('Sample rate changed during measurement')
        return self.fft.read_psd()

    @contextmanager
    def tone(self, dac, adc, index):
        try:
            self.generator.tone(index * self.df, channel=dac)
            psd = self.spectrum(adc)
            if not np.isfinite(psd[index]) or psd[index] <= 0 or np.argmax(psd[1:]) + 1 != index:
                raise RuntimeError(f'Expected DAC{dac} tone in ADC{adc} bin {index}. Check the loopback.')
            yield psd
        finally:
            self.generator.mute(dac)

    def crosstalk(self, dac, adc, bins):
        levels = []
        for index in bins:
            with self.tone(dac, adc, index) as signal:
                leakage = self.spectrum(1 - adc)
                levels.append(10 * np.log10(leakage[index] / signal[index]))
            print(index * self.df, levels[-1])
        return levels

    def distortion(self, bins, filtered=False):
        levels = []
        for index in bins:
            if filtered:
                input(f'Place {index * self.df / 1e6:.1f} MHz low-pass filter between DAC0 and ADC0')
            with self.tone(0, 0, index) as psd:
                harmonics = psd[[2 * index, 3 * index]]
                levels.append(10 * np.log10(harmonics / psd[index]))
            print(index * self.df, 10 * np.log10(psd[index]), *levels[-1])
        return np.asarray(levels).T
