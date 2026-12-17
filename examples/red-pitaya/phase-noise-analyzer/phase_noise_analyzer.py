import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from koheron_examples.phase_noise import CheckedPhaseNoiseAnalyzer


class PhaseNoiseAnalyzer(CheckedPhaseNoiseAnalyzer):
    def get_phase_snapshot(self):
        # Preserve the existing Red Pitaya client return shape.
        sequence, bits, scale, valid, samples = super().get_phase_snapshot()
        return (sequence, bits, scale, valid), samples
