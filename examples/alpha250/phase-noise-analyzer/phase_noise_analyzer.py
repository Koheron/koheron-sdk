import sys
from pathlib import Path

from koheron import command

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from koheron_examples.phase_noise import CheckedPhaseNoiseAnalyzer


class PhaseNoiseAnalyzer(CheckedPhaseNoiseAnalyzer):
    @command()
    def set_sampling_frequency(self, rate_hz):
        return self.client.recv_bool()

    @command()
    def get_sampling_frequency(self):
        return self.client.recv_uint32()

    @command(classname="ClockGenerator")
    def set_reference_clock(self, val):
        pass
