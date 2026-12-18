# Red Pitaya phase-noise analyzer tests

## DAC0 to ADC0 validation

Use ADC0's LV input range. The FPGA uses half of the DAC digital full scale; the analog voltage depends
on the output load. The generator and mixer LOs have independent phase paths, so
injected PM remains measurable through the loopback.

```sh
HOST=192.168.1.84 .venv/bin/python3 examples/red-pitaya/phase-noise-analyzer/test.py
```

The script compares an unmodulated carrier with a 0.1 rad peak sine PM tone at
FFT bin 64. Its expected integrated phase power is 0.005 rad². It saves both
spectra in `tmp/tests/red-pitaya-phase-noise-analyzer/loopback-r*-b*-pm*.npz` and checks
agreement within 5%. It restores the previous analyzer and DAC settings, including
the nominal LOs and tracking state. Set `PHASE_BITS`, `CIC_RATE` and `PM_RADIANS`
to exercise other precision settings, decimation rates and PM amplitudes.
The PM client is reused from `examples/alpha250/phase-modulator` and reads the
125 MHz clock from the board.

Carrier power uses the nominal ±1 V ADC range and a 50 ohm equivalent load;
it is an estimate without per-board gain/frequency calibration. The multiplier
scaling follows [AMD PG104](https://docs.amd.com/r/en-US/pg104-cmpy/Output-Product-Range).
A DAC/ADC loopback shares the board clock and measures residual path noise;
an external carrier is needed to characterize independent source phase noise.

## Continuous DMA FPGA validation (1.2.0)

The latest 24-bit Cartesian shared-extractor build uses 13169 LUTs, 20586
registers, 45.5 block RAM tiles and 63 DSP slices at placement on the Zynq-7010.
Vivado 2025.1 routed setup/hold and bus-skew checks passed (WNS +0.421511 ns, WHS +0.007958 ns;
15 bus-skew constraints checked). There were no unconstrained internal endpoints;
inherited external I/O-delay omissions remain. The block-design assertions
check both ADC/reference selection paths, 24-bit
CORDIC rounding, full-history reset, packet metadata and cyclic SG DMA.
The shared Cartesian precision and quantizer timing improvements also build
on ALPHA250 and ALPHA250-4.
The [continuous DMA hardware results](tests/hardware-validation.md) cover
PM calibration, acquisition cadence, settings changes and the remaining
small-signal error on this image.

## Hardware results before continuous DMA

These measurements and utilization figures predate version 1.2.0. See the
[current hardware results](tests/hardware-validation.md) for continuous DMA.

Validated on a Red Pitaya with DAC0 connected to ADC0 (LV): all nine precision
settings measured the 0.1 rad PM tone at 6103.515625 Hz within 0.16% of the
expected 0.005 rad². At CIC 67 and maximum precision, the error was +0.15%.
Both signs of a 100 kHz LO offset caused reported overrange at +8 bits; reducing
precision recovered acquisition without a DMA error. Rapid precision changes
kept snapshot validity and scale consistent. Both signs of a 4 MHz LO offset
also triggered the upstream accumulator guard at the default precision and
recovered without a DMA error. With maximum precision, a 10 mrad PM tone
measured within 0.6% of expected power at LO offsets of 0 and ±40 kHz.
Slow tracking reduced initial LO offsets of +0.25 Hz and −0.25 Hz to below
0.025 Hz in about five seconds, and disabling tracking restored the nominal LO.

The selectable output step does not establish a calibrated noise floor or
small-signal accuracy. A carrier-phase sweep with the same FPGA image measured
a 1 mrad PM tone with power errors of −29% to +22%; other alignments in earlier
sweeps produced still larger errors. A 10 mrad tone was much more accurate. The
responsible stage has not been isolated; increasing the CORDIC width alone
did not remove the weak-tone bias.

Cached PFFFT plans and aligned buffers use ARM NEON on the Cortex-A9. Combined
with overlapped tracking and DMA, shorter capture packets and reuse of the
integer drift fit, this improves acquisition throughput without
changing the Welch window, overlap, bin spacing or phase-noise density
normalization. PFFFT is vendored with its license in the instrument archive;
no FFT runtime package is required on the board. Detrending and segment mean
removal now run inside each FFT worker, avoiding a separate float array.
Phase snapshots convert a signed difference using an unsigned 32-bit magnitude,
avoiding ARM's software 64-bit-to-float helper without overflowing at the
signed-input endpoints. When tracking is enabled, the next DMA starts after
the drift fit and overlaps snapshot conversion as well as spectral processing.
The sample preparation loop is unrolled fourfold to pipeline independent
Cortex-A9 VFP operations. Its double-precision arithmetic and rounding order
are unchanged; a board benchmark with a large signed-count ramp and small PM
produced identical PSD bins before and after this change.
With tracking off and one spectrum per average, measured rates were:

| CIC rate | Fused preparation baseline | With unrolled preparation |
| --- | --- | --- |
| 4 | 41.1 spectra/s | 44.8 spectra/s |
| 20 | 23.1 spectra/s | 23.1 spectra/s |

These are ten-second measurements on the loopback board with the web page
closed; both baseline comparisons were repeated in the same session.
CPU load at CIC 20 fell from about 69% to 62% across the two CPU cores.
The fastest rate is limited by phase and FFT processing; CIC 20 is
capture-limited. Snapshot RPCs can still wait for processing, now about 21 ms
at CIC 20 instead of 23 ms. No DMA errors or overrange packets were observed
during these benchmarks.
With slow tracking enabled at CIC 20, the analyzer delivered 22.7 spectra/s
with a 0.00181 Hz residual LO error. Five coherent live phase captures agreed
with SciPy's Welch estimator to below 7 parts per million of the peak density
in maximum absolute PSD difference.

Vivado 2025.1 implementation passed the configured setup/hold/pulse-width and
bus-skew checks (WNS 0.175 ns, WHS 0.012 ns), with no unconstrained internal
endpoints. The inherited board constraints still omit some external I/O delays.
At placement the design uses 13122 LUTs, 18734 registers, 26 block RAMs and
53 DSP slices.

Validate the phase-rounding connections after generating the Vivado project:

```sh
source /tools/Xilinx/2025.1/Vivado/settings64.sh
PNA_VIVADO_SETTINGS=/tools/Xilinx/2025.1/Vivado/settings64.sh \
    bash examples/red-pitaya/phase-noise-analyzer/tests/run-fpga.sh
.venv/bin/python3 examples/alpha250/phase-noise-analyzer/tests/check_cartesian_precision.py
vivado -mode batch -source examples/red-pitaya/phase-noise-analyzer/tests/check_fpga.tcl \
    -tclargs tmp/examples/red-pitaya/phase-noise-analyzer/stemlab-125-14/fpga/phase-noise-analyzer.xpr
```

### Live sample coverage

The header beside FPS and connection status shows recent **Coverage**, with 100% as the target.
It measures sample time included in accepted FFT windows after decimation,
counting overlap once. The display uses approximately ten seconds of acquisition
updates; its tooltip includes the total since acquisition reset. Queued data is
excluded until analyzed or skipped. Settings changes restart the coverage history.
A skipped FFT hop can still leave full sample coverage when adjacent windows
cover its samples. This percentage is separate from the number of independent
averages and from hardware sample-gap reporting.

### Processing capacity

The header's **Queue** badge shows queued sample time. Hover it for required and
estimated processing rates, buffer retention and shared stage timings. Amber
indicates insufficient estimated capacity or a queue beyond half its buffer.
Every accepted FFT enters the average; spectrum/jitter publication is capped at
30 Hz. Shared native-order averaging, retained buffers and ARM window preparation
are documented in the [shared PNA processing guide](../../../server/drivers/phase-noise/README.md#processing-capacity-and-display-cadence).
