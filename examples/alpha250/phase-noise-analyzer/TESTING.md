# ALPHA250 phase-noise analyzer tests

## Validation

Run the software integration regressions (Docker C++/web images and a Python
environment with the Koheron client, NumPy and SciPy):

```sh
bash examples/alpha250/phase-noise-analyzer/tests/run.sh
```

Run the host regression from the repository root (Python 3 and a C++23 compiler):

```sh
CXX=g++-13 python3 examples/alpha250/phase-noise-analyzer/tests/test_phase_calibration.py
CXX=g++-13 python3 examples/alpha250/phase-noise-analyzer/tests/test_phase_modulator.py
NODE_PATH=web/node_modules node --test examples/alpha250/phase-noise-analyzer/tests/test_signal_generator.cjs
make CFG=examples/alpha250/phase-noise-analyzer/config.mk server N_CPUS=2
make CFG=examples/alpha250/phase-noise-analyzer/config.mk web
make CFG=examples/alpha250/phase-noise-analyzer/config.mk fpga N_CPUS=4
make CFG=examples/alpha250/phase-noise-analyzer/config.mk timing
```

The regression checks every supported rate against exact integer CIC gain,
including the maximum rate, power-of-two rates, and truncation-bit boundaries.
The simulated-MMIO regression also checks sample-clock selection, read-only
generator discovery, mute/resume and independence of DAC/reference settings.
Host web checks cover the open DAC panel, checked editing, references and exports,
averaging progress, display cadence, retry, navigation recovery and teardown.
FPGA builds enforce routed timing, including the packaged CDC bus-skew constraints.
After `make xpr`, check the actual block-design connections and address window:

```sh
source /tools/Xilinx/2025.1/Vivado/settings64.sh
vivado -mode batch -source examples/alpha250/phase-noise-analyzer/tests/check_fpga.tcl \
  -tclargs tmp/examples/alpha250/phase-noise-analyzer/fpga/phase-noise-analyzer.xpr
```

On a board, apply a known low-frequency electrical phase modulation, compare
phase amplitude at rates 16, 20, and 32, and switch rates during acquisition.
Check that settled phase, PSD, and jitter agree with the expected modulation.
Sweep modulation frequency separately to assess the measurement passband.

All numeric web controls use selected-digit tuning by default, including local oscillators, acquisition settings, delay, and DAC angles, duty cycle and seed. Click a digit and scroll anywhere while the input retains focus; Left/Right selects its place, Up/Down tunes it. F2 or Ctrl+A selects the complete value for keyboard entry; Enter applies and Escape cancels. Integer fields reject fractions and out-of-range values. Local-oscillator display units can be changed without writing hardware.

## Continuous DMA hardware validation (1.4.0)

On ALPHA250, DAC1 → ADC0 measured a 10 MHz carrier with 10 kHz, 1° peak sine
PM at CIC rates 16, 20, 60 and 100 and extra precision bits 0, 4 and 8. All
twelve measurements were within 1% of the injected phase amplitude after DAC
startup settling. The range endpoints also passed at +8 bits: CIC 4 with
10 kHz PM and CIC 8192 with 300 Hz PM (5.37-second spectrum windows).
DAC0’s generator settings were preserved for its ALPHA250-4 connection.

At CIC 20 with tracking off and one spectrum per average, 20-second runs
produced about 46 spectra/s with no new overrange, DMA errors or sample gaps.
A separate 30-second run with 60 full spectrum reads/s delivered 42.6 fresh
spectra/s. Every frame was valid, the largest fresh-spectrum interval was
40 ms, and no capture-error counter increased. This exercises RPC traffic;
it does not measure browser drawing time.
Pausing the server CPU for one second left FPGA acquisition running: 611
packets completed, exceeding the 512-packet ring. After resume, the analyzer
published a fresh valid PM spectrum without a capture error. A forced S2MM
halt raised the DMA-error counter and automatically recovered in a new epoch.
Slow tracking reduced a +0.25 Hz LO offset to approximately 0.003 Hz in
15 seconds without new capture errors. Switching from CIC 8192 back to 20 recovered without waiting for the
slow window (the synchronous setting/reply round trip took under 10 ms).
These checks establish recovery in these conditions; they do not
guarantee continuous service under every load or exhaustive processing of all
acquired samples.

The later shared 24-bit Cartesian build passes Vivado 2025.1 routed setup/hold
and bus-skew checks (WNS +0.076660 ns, WHS +0.040732 ns). Board validation of
that revision remains pending. External I/O-delay omissions in the board constraints remain;
there were no unconstrained internal endpoints.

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
