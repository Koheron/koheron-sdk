"""Shared RPC and numerical client for single-channel PNA designs."""
import numpy as np
from scipy import signal
import struct
import time
from koheron import command


@command()
def get_spectrum_snapshot(self):
    """Common metadata tuple and signed float-radian density vector."""
    metadata = self.client.recv_tuple("QIIdIIIIIddddIdI")
    size, = struct.unpack(">I", self.client.recv_all(4))
    if size % 4:
        raise ValueError("Invalid spectrum byte length")
    values = np.frombuffer(self.client.recv_all(size), dtype="<f4")
    return metadata, values


@command(classname="PhaseNoiseAnalyzer")
def get_stream_status(self):
    """New segment count, ring overruns, FFT length, hop length, Welch depth."""
    return self.client.recv_tuple("QQIII")


@command(classname="PhaseNoiseAnalyzer")
def get_stream_coverage(self):
    """Acquisition epoch, unique covered chunks and accounted sample-span chunks."""
    return self.client.recv_tuple("QQQ")


@command(classname="PhaseNoiseAnalyzer")
def get_stream_performance(self):
    """Service/FFT/average/publication/copy/queue/retention ms, required/capacity Hz."""
    return self.client.recv_tuple("ddddddddd")


@command(classname="PhaseNoiseAnalyzer")
def get_fft_performance(self):
    """Fit, window preparation, transform, density reduction and paired wait ms."""
    return self.client.recv_tuple("ddddd")


@command()
def get_phase_snapshot(self):
    sequence, bits, radians_per_count, valid = self.client.recv_tuple('QIf?')
    phase = np.frombuffer(self.client.recv_all(self.npts * 4), dtype='<f4')
    return sequence, bits, radians_per_count, valid, phase


class SingleChannelPhaseNoiseAnalyzer:
    get_spectrum_snapshot = get_spectrum_snapshot
    get_stream_status = get_stream_status
    get_stream_coverage = get_stream_coverage
    get_stream_performance = get_stream_performance
    get_fft_performance = get_fft_performance

    def __init__(self, client):
        self.client = client
        self.npts = 65536

    def set_dds_freq(self, channel, freq):
        """Compatibility alias that also invalidates analyzer acquisitions."""
        return self.set_local_oscillator(channel, freq)

    @command()
    def set_local_oscillator(self, channel, freq_hz):
        """Set the analyzer reference and discard settling data; DAC settings stay independent."""
        pass

    @command()
    def set_phase_precision(self, bits):
        return self.client.recv_bool()

    @command()
    def get_precision_status(self):
        return self.client.recv_tuple('IIdIQQQdd')

    get_phase_snapshot = get_phase_snapshot

    @command()
    def set_cic_rate(self, rate):
        pass

    @command()
    def get_parameters(self):
        return self.client.recv_tuple('IfIIIddIfI')

    @command()
    def get_phase_noise(self):
        """Current server spectrum in rad²/Hz, including DC and Nyquist."""
        return self.client.recv_vector(dtype='float32')

    @command()
    def set_tracking_enabled(self, enabled):
        """Track the selected ADC; disabling restores both nominal LO settings."""
        pass

    @command()
    def set_tracking_bandwidth(self, bandwidth_hz):
        pass

    @command()
    def set_tracking_max_step(self, max_step_hz):
        pass

    @command()
    def set_tracking_max_correction(self, max_correction_hz):
        pass

    @command()
    def get_tracking_parameters(self):
        """enabled, requested/effective BW, step/total limits, nominal LOs,
        applied corrections, measured LO-minus-input offsets, lock flags.
        Frequencies are Hz; the two-channel fields are ordered ADC0, ADC1.
        """
        return self.client.recv_tuple('?dddddddddd??')

    @command()
    def set_channel(self, channel):
        pass

    @command()
    def get_dma_status(self):
        # Completed packets, consumed packets, hardware epoch, sample-gap captures.
        return self.client.recv_tuple('QQQQ')

    @command()
    def get_average_status(self):
        return self.client.recv_tuple('II')

    @command()
    def set_fft_navg(self, navg):
        pass

    @command()
    def save_config(self):
        pass

    @command()
    def save_config_checked(self):
        """Return whether the server saved settings; requires a checked-save RPC."""
        return self.client.recv_bool()

    @command()
    def set_analyzer_mode(self, mode):
        pass

    @command()
    def set_interferometer_delay(self, delay_s):
        pass

    @command()
    def get_carrier_power(self, navg):
        return self.client.recv_double()

    @command()
    def get_phase(self):
        # The server returns radians with CIC/FIR gain correction applied.
        return self.client.recv_array(self.npts, dtype='float32')

    def _next_phase(self, previous):
        # Allow a full window and the settling hops after a settings change.
        deadline = time.monotonic() + 1.0 + 4 * self.npts / self.fs
        while True:
            # Poll the small status tuple before transferring 256 KiB of samples.
            _, _, _, state, sequence, *_ = self.get_precision_status()
            if state not in (0, 1):
                reason = {2: "overrange", 3: "DMA error", 4: "sample gap"}.get(state, f"state {state}")
                raise RuntimeError(f"Invalid phase capture ({reason})")
            if state == 1 and sequence != previous:
                # Read the common wire format before board-specific tuple reshaping.
                sequence, _, _, valid, phase = get_phase_snapshot(self)
                if not valid:
                    raise RuntimeError("Phase capture invalidated during acquisition")
                if sequence != previous:
                    return sequence, phase
            if time.monotonic() >= deadline:
                raise TimeoutError("Timed out waiting for a new valid phase capture")
            time.sleep(min(0.05, self.npts / (4 * self.fs)))

    def phase_noise(self, navg=1, window='hann', verbose=False, *, min_carrier_dbm=None):
        """Average distinct valid captures, optionally checking live carrier power.

        Power is measured separately after each snapshot. Choose a minimum for
        your input path if missing or weak carriers should abort the average.
        """
        if not isinstance(navg, (int, np.integer)) or navg < 1:
            raise ValueError("navg must be a positive integer")
        if min_carrier_dbm is not None and not np.isfinite(min_carrier_dbm):
            raise ValueError("min_carrier_dbm must be finite")
        self.fs = self.get_parameters()[1]
        win = signal.get_window(window, Nx=self.npts)
        f = np.arange((self.npts // 2 + 1)) * self.fs / self.npts
        psd = np.zeros(f.size)

        previous = None
        power = 0

        for i in range(navg):
            if verbose:
                print("Acquiring sample {}/{}".format(i + 1, navg))

            previous, phase = self._next_phase(previous)
            if verbose or min_carrier_dbm is not None:
                level = self.get_carrier_power(40)
                if min_carrier_dbm is not None and (not np.isfinite(level) or level < min_carrier_dbm):
                    raise RuntimeError(f"Carrier power {level:g} dBm fails minimum {min_carrier_dbm:g} dBm")
                power += level
            psd += np.abs(np.fft.rfft(win * signal.detrend(phase, type="linear"))) ** 2

        if verbose:
            print(power / navg)

        psd /= navg
        psd /= (self.fs * np.sum(win ** 2)) # rad^2/Hz
        psd[1:-1] *= 2.0 # One-sided density; do not double DC or Nyquist

        # Divide by 2 because phase noise in dBc/Hz is defined as L = S_phi / 2
        # https://en.wikipedia.org/wiki/Phase_noise
        with np.errstate(divide="ignore"):
            psd_dB = 10.0 * np.log10(psd / 2.0) # dBc/Hz
        return f, psd_dB

    def frequency_noise(self, navg=1, window='hann', verbose=False, *, min_carrier_dbm=None):
        f, psd_dB = self.phase_noise(navg, window, verbose, min_carrier_dbm=min_carrier_dbm)
        with np.errstate(divide="ignore"):
            psd_freq = psd_dB + 10.0 * np.log10(2.0) + 20.0 * np.log10(f)
        return f, psd_freq
