# ALPHA250 chirp response measurement tests

## Offline checks

```sh
.venv/bin/python -m pytest examples/alpha250/adc-dma-chirp/tests -q
source /tools/Xilinx/2026.1/Vivado/settings64.sh
vivado -mode batch -nolog -nojournal -source examples/alpha250/adc-dma-chirp/tests/run_sim.tcl
vivado -mode batch -nolog -nojournal -source examples/alpha250/adc-dma-chirp/tests/run_dds_sim.tcl
```

The RTL tests check integer recurrence, repeat acquisitions, exact sample and
packet counts, sample ordering under stalls, overflow, clipping, tapers and
return to zero. The DDS simulation checks sine values and propagation of all
valid tags through the actual AMD IP. Python tests include a known filter,
gain and delay. None of these tests connects to a board.

Validated offline with Vivado 2026.1 on XC7Z020-2: bitstream generation passed
with setup slack +0.145 ns, hold slack +0.039 ns and all eight bus-skew
constraints met. Placed utilization was 5,582 LUTs, 8,942 registers, 17.5 block
RAM tiles and 10 DSPs. The inherited board constraints leave 14 input and 25
output ports without delay constraints. The ARM server cross-compiled; all
three Vivado testbenches and eight Python tests passed. An additional full-size
synthetic filter/delay check verified the whole-record processing.

An initial ALPHA250 DAC0-to-ADC0 hardware run acquired and downloaded all
67,108,864 samples in approximately 2.4 seconds, with every DMA descriptor
complete and no FIFO-overflow or near-rail flags. ADC extrema were -31,344
and 31,904 codes. The estimated magnitude was approximately -0.34 dB at
100 kHz and -4.83 dB at 100 MHz. This verifies the acquisition and processing
path; analog accuracy has not been checked against an independent instrument.

A subsequent capture with an external low-pass filter, divided by the direct
loopback response, showed a -3 dB cutoff near 25.7 MHz, approximately 0.05 dB
low-frequency insertion loss, and about 59 dB attenuation at 50 MHz. An
anomalous response point at 100 MHz remains unexplained; the upper-band result
and deep-stopband phase should not be treated as validated filter measurements.
