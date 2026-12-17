"""Checked V1 captures for the single-channel phase noise examples."""
import time

import numpy as np

from koheron import command
from koheron.phase_noise import SingleChannelPhaseNoiseAnalyzer, get_phase_snapshot


class CheckedPhaseNoiseAnalyzer(SingleChannelPhaseNoiseAnalyzer):
    @command()
    def save_config_checked(self):
        """Return whether the server saved settings; requires a checked-save RPC."""
        return self.client.recv_bool()

    def phase_noise(self, navg=1, window='hann', verbose=False, *, min_carrier_dbm=None):
        """Average distinct valid captures, optionally checking live carrier power."""
        return _CheckedAverage(self, min_carrier_dbm).phase_noise(navg, window, verbose)

    def frequency_noise(self, navg=1, window='hann', verbose=False, *, min_carrier_dbm=None):
        return _CheckedAverage(self, min_carrier_dbm).frequency_noise(navg, window, verbose)


class _CheckedAverage(SingleChannelPhaseNoiseAnalyzer):
    """Use the package's estimators with a fresh sequence cursor per average."""

    def __init__(self, analyzer, min_carrier_dbm):
        if min_carrier_dbm is not None and not np.isfinite(min_carrier_dbm):
            raise ValueError("min_carrier_dbm must be finite")
        super().__init__(analyzer.client)
        self.analyzer = analyzer
        self.npts = analyzer.npts
        self.previous = None
        self.minimum = min_carrier_dbm

    def get_parameters(self):
        parameters = self.analyzer.get_parameters()
        self.analyzer.fs = parameters[1]
        return parameters

    def get_carrier_power(self, navg):
        level = self.analyzer.get_carrier_power(navg)
        if self.minimum is not None and (not np.isfinite(level) or level < self.minimum):
            raise RuntimeError(f"Carrier power {level:g} dBm fails minimum {self.minimum:g} dBm")
        return level

    def get_phase(self):
        # Allow a full window and the settling hops after a settings change.
        deadline = time.monotonic() + 1.0 + 4 * self.npts / self.fs
        while True:
            # Poll the small status tuple before transferring 256 KiB of samples.
            _, _, _, state, sequence, *_ = self.analyzer.get_precision_status()
            if state not in (0, 1):
                reason = {2: "overrange", 3: "DMA error", 4: "sample gap"}.get(state, f"state {state}")
                raise RuntimeError(f"Invalid phase capture ({reason})")
            if state == 1 and sequence != self.previous:
                # Read the common wire format before board-specific tuple reshaping.
                sequence, _, _, valid, phase = get_phase_snapshot(self.analyzer)
                if not valid:
                    raise RuntimeError("Phase capture invalidated during acquisition")
                if sequence != self.previous:
                    self.previous = sequence
                    return phase
            if time.monotonic() >= deadline:
                raise TimeoutError("Timed out waiting for a new valid phase capture")
            time.sleep(min(0.05, self.npts / (4 * self.fs)))
