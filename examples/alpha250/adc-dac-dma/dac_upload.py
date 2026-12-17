"""ALPHA250 DMA waveform geometry."""
from koheron.dac_upload import DacUpload as _DacUpload

N_PTS = 64 * 1024
N_DESC_MAX = 256


class DacUpload(_DacUpload):
    capacity_words = N_PTS * N_DESC_MAX
