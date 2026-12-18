# ALPHA250 DPLL tests and build results

## Host checks

```sh
make CFG=examples/alpha250/dpll/config.mk web server drivers_json
bash examples/alpha250/dpll/tests/run-host.sh
bash examples/alpha250/dpll/tests/run-p-path.sh
bash examples/alpha250/dpll/tests/run-dac-mux.sh
bash examples/alpha250/dpll/tests/run-monitor.sh
```

The host script requires g++-13, Eigen, NumPy/SciPy, and `typescript` and `jsdom`
(listed in `web/package.json`, install there with `npm install`). Set `NODE_PATH`
if they are installed elsewhere. It tests coefficient generation and the
acknowledged programming protocol with address/undefined-behavior sanitizers.
It delegates to the [shared host runner](../../../server/drivers/phase-noise/tests/README.md)
and also covers monitor acquisition and Python clients without Vivado. Set
`PNA_TEST_MODE=docker` to use the SDK test images. The historical detector and
integer-gain references live in `tests/reference/`; production feedback wiring
checks instantiate `split_detector::create`.
The web tests mount the actual templates, driver adapters and shared
frequency editor with a simulated transport. They check read-only startup,
channel isolation, signed/zero gain validation, frequency units and limits,
clock/routing commands, failure handling and disposal.

These are build and host checks. They do not validate board lock performance,
loop stability or FPGA timing. `run-monitor.sh` also simulates coherent status,
reset and metadata transfer between the 250 MHz and 143 MHz domains. FPGA
feedback simulation checks remain in `tests/run-fpga.sh`.

## Full FPGA build

```sh
make -j4 CFG=examples/alpha250/dpll/config.mk all
make CFG=examples/alpha250/dpll/config.mk timing
vivado -mode batch -nolog -nojournal -notrace \
  -source examples/alpha250/dpll/tests/check_table_design.tcl \
  -tclargs tmp/examples/alpha250/dpll/fpga/dpll.xpr \
  tmp/tests/alpha250-dpll/full-design
vivado -mode batch -nolog -nojournal -notrace \
  -source examples/alpha250/dpll/tests/check_monitor_design.tcl \
  -tclargs tmp/examples/alpha250/dpll/fpga/dpll.xpr
vivado -mode batch -nolog -nojournal -notrace \
  -source examples/alpha250/dpll/tests/test_monitor_stream.tcl \
  -tclargs tmp/examples/alpha250/dpll/fpga/dpll.xpr
vivado -mode batch -nolog -nojournal -notrace \
  -source examples/alpha250/dpll/tests/test_split_cic.tcl \
  -tclargs tmp/examples/alpha250/dpll/fpga/dpll.xpr
vivado -mode batch -nolog -nojournal -notrace \
  -source examples/alpha250/dpll/tests/test_extractor_latency.tcl \
  -tclargs tmp/examples/alpha250/dpll/fpga/dpll.xpr
```

The normal build enforces routed setup, hold, pulse-width and bus-skew checks
before writing the bitstream. The additional design check verifies the full
instrument top, 250 MHz clocks, both selected controllers and all eight table
gain paths. Physical optimization adds no pipeline stages and retains the
startup clock-phase timing constraints.
The extractor's final register follows scale selection and zero handling, so
unwrapping starts from a registered phase word without adding a feedback clock.
Gain acceptance has its own programming stage. The former vendor-CORDIC
netlist's fixed register placements are removed so the combined instrument can
be placed and qualified afresh.
The monitor stream simulation uses the shared CIC RTL and imports the production
clock converter and FIR configurations. It checks ordering, sustained throughput at R=4/20/8192,
sample-gap reporting under backpressure and recovery after an epoch reset.
Build results and hardware measurements are reported separately in the
[latency notes](tests/gain_latency/README.md#integration-and-hardware-status).

### Residual normalization build (2026-10-10)

The extractor now registers the normalized residual coordinate on the existing
final CORDIC edge. This replaces three reciprocal ROM reads and a late scale
mux with one read, preserving the 15-clock extraction latency and output bits.
Both DPLL channels use the change; the standard PNA vendor CORDIC is unaffected.

```sh
make -j4 CFG=examples/alpha250/dpll/config.mk \
  TMP=tmp/rtl-residual-normalized VIVADO_VERSION=2026.1 MODE=development \
  N_CPUS=4 ENFORCE_TIMING=1 fpga
```

This fresh full build produces `dpll.bit`. At the unchanged 250 MHz clock,
setup slack improves from **-0.077903 ns** to **+0.014889 ns**; hold slack is
**+0.041407 ns**, with zero total negative slack/pulse-width violation and all
**12 bus-skew checks** passing. No constraints, implementation directives or
pipeline depths were changed. Setup margin remains small and must be checked
again after further edits. Synthesis removes **422 LUTs and eight registers**;
the final routed design uses 21,922 LUTs, 30,987 registers, 101 DSPs and 36 BRAM
tiles.

The full `check_table_design.tcl` passes, including both extractors' two-DSP
structures/register settings, controller paths and gain-programming constraints.
Paths through the extractors have +0.187/+0.021 ns setup slack. Standalone
arithmetic, before/after bit equivalence and production mixer/extractor latency
simulations pass; details are in the
[phase-extraction notes](tests/phase_extraction/README.md#registered-residual-normalization-2026-10-10).

**Hardware tests:** none for this revision. Existing board constraints still
leave 14 inputs and 41 outputs without I/O delays; the passing build qualifies
the currently constrained paths.

### Combined PR 780/782 build (2026-10-07)

The complete ALPHA250 instrument builds at 250 MHz with Vivado 2025.1.
Strict timing enforcement passes before writing `dpll.bit` and packaging
`dpll.zip`: setup slack **+0.006867 ns**, hold slack **+0.024832 ns**, zero total
negative slack and all **10 bus-skew constraints** passing. Setup margin is
small; subsequent logic or placement changes require qualification again.
The full design was synthesized and placed afresh. After adding the guarded
reference-launch routing hook, post-route optimization was rerun from the same
route checkpoint, followed by the normal strict build and packaging steps.
The routing hook checks identical data, clock, enable, reset and initialization
before using an existing projection register for two reference-carry inputs.
It adds no latency.

The final critical path is programming-state control to an applied-bank
register's enable, with a 4 ns requirement. Held programming address/data
inputs have a 12 ns requirement and +3.405 ns setup margin; the write strobe
and bank commits retain 4 ns requirements. Routed utilization is **22,338 LUTs**,
**31,089 flip-flops**, **101 DSPs** and **36.5 BRAM tiles**.

The single additional feedback clock is the RF DAC output register: Fast P/I
and accurate P/I register delays are **60/84/136/140 ns**, respectively.
All accurate gains retain four-clock latency. The generated configuration and
both controllers' extractor, gain, detector and selector timing checks pass.
Explicit DAC checks pass at startup phase 0 (setup +1.022 ns, hold +0.090 ns)
and the normal 56-step phase (setup +0.022 ns, hold +1.090 ns).

The DAC mux regression covers both its unchanged one-clock default and the
DPLL two-clock selection, each for 10,002 cycles. Independent four-clock gain
vectors pass 55,408 cycles; controller arithmetic passes 33,890 cycles, mapped
DSP controllers pass 19,548 cycles, and the two-controller programming test
passes 200,452 cycles with 4,352 transactions, 4,096 writes and 128 commits.
The production frontend, phase/history, host/web and monitor regressions pass.
The combined instrument was installed on ALPHA250 `192.168.1.13` on
2026-10-07. Chrome tests with DAC0→ADC0 and DAC1→ADC1 verified both
DDS loopbacks, monitor acquisition, gain readback, and manual Fast P+I
calibration. A +1 kHz input/reference offset on ADC0 measured
−999.999982 Hz phase slope. Both Fast paths reported within range at
31.25 MHz. These tests do not establish closed-loop stability or analog latency.

The hardware test exposed two UI defects, now fixed: an expected Fast-mode
calibration rejection disconnected the ES5 build, and a valid all-zero
spectrum was misleadingly labelled as settling. The UI now retains the
connection, identifies integrators 1 and 3, and visibly recommends greater
phase precision when no noise is resolved. At decimation 200 and +8-bit
precision the tested monitor achieved 100% coverage; decimation 50 exceeded
the measured processing capacity. Original settings were restored after testing.
Follow-up Chrome tests verified CSV (including live and reference spectra) and
PNG exports, eight-spectrum averaging, invalid frequency/decimation rejection,
1 Hz digit tuning, and negative fractional gain readback. Escape now cancels
gain drafts from sign buttons as well as the exponent input. Gain editors retain the last nonzero
exponent while zeroed within the current page. Arrow keys tune by 1/16 octave;
Shift+Arrow keys tune by one octave. Changes still require Enter or Apply. Live/empty plot
states retain identical plot and control bounds; no extra feedback panels were
added. Original settings were restored after these checks.

External I/O timing coverage remains at the board constraints' existing 14 inputs and 41 outputs
without delay constraints; lock, stability, phase noise and analog latency
still require hardware measurements.

### Historical PR 782 Fast P + I build (2026-10-07)

Before integrating PR 780, the ALPHA250 instrument built with Vivado 2025.1 at
250 MHz, including
the shared accurate extractor, manual Fast P + I controller and monitor.
Synthesis, placement and routing completed; after the placement-only hook change,
the final physical optimization step was rerun using the existing synthesis and
route checkpoints. Strict timing enforcement passed before writing `dpll.bit`
and packaging `dpll.zip`: setup slack **+0.004494 ns**, hold slack **+0.026840 ns**,
zero total negative slack and all **nine bus-skew constraints** passing.
This leaves little setup margin; subsequent logic or placement changes require
the full timing checks again.

Routed utilization is **24,147 LUTs**, **33,930 flip-flops**, **91 DSPs** and
**36.5 BRAM tiles**. Both controllers' accurate and fast gain paths pass their
individual timing checks. The held gain-programming address/data fields have
an 8 ns requirement, while write strobes, bank selection and feedback retain
their 4 ns requirement. DAC setup and hold pass at both initial phase 0 and
the normal 56-step startup shift.
External I/O timing coverage remains incomplete: Vivado reports 14 inputs and
41 outputs without delay constraints. The passing checks use the existing board
constraints; external-interface validation still requires hardware measurements.

Production RTL, independent Q8 gain-product vectors, table programming,
host/web and shared-monitor checks pass. The frontend response simulation covers
a 31.25 MHz carrier, arbitrary lock phase, a 10-degree phase step and both mode
handoffs. Other carriers and hardware lock, phase noise, stability and analog
latency have not been characterized. The new instrument has not been installed
on a board. These timing results qualify the original PR 782 revision, not the
combined extractor/programmer design; the combined build is recorded separately.
