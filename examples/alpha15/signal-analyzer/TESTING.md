# ALPHA15 signal analyzer tests

## Host checks

The regression suite requires Node.js, `typescript` and `jsdom` (see
`web/package.json`), resolved through `NODE_PATH` if installed outside the repo:

```sh
bash web/tests/run.sh alpha15
g++ -std=c++23 -Wall -Wextra -Werror -I. -Iserver/external_libs -I/usr/include/eigen3 \
    examples/alpha15/signal-analyzer/tests/test_acquisition.cpp \
    -o /tmp/alpha15-test-acquisition
/tmp/alpha15-test-acquisition
```

It mounts the actual templates and shared workspace with simulated board I/O,
and checks startup, channel/window commands, band pacing and frequency order,
voltage conversions, pause, reference metadata, history reset, exports,
connection failure, teardown, in-flight settings changes, malformed band retry,
frame metadata ownership, fresh-band sequence gating, acquisition generations,
and logarithmic rendering reduction. The C++ regression checks clearing and
refilling the 16-frame average, publication readiness and snapshot ownership.
Shared FFT regressions are documented in `examples/alpha250/fft/tests/README.md`.
Precision-DAC transport and editing are shared under `web/precision-channels`;
the temperature and supply readout templates are under `web/temperature-sensor`
and `web/power-monitor`, alongside shared telemetry renderers. Clock, temperature
and supply RPC adapters are also shared and support both Promise and callback
reads. Board polling uses the shared one-second instrument lifecycle. Input-range
and multiband acquisition adapters remain local. CI builds this interface and
runs both the browser suite and sanitized C++ acquisition checks.
These are host checks; numerical calibration, board acquisition and FPGA timing
need separate hardware/build validation.

## Filter simulation

With Vivado on the path, generate the project and run the XSim regression
from the repository root.

```sh
make xpr CFG=examples/alpha15/signal-analyzer/config.mk
bash examples/alpha15/signal-analyzer/tests/run-headroom.sh
```

The test drives the generated CIC at both rates with single-channel and
combined ADC codes and checks the FIR gain independently. Sums and differences
need 19 signed bits. One extra sign bit protects the negative rail against CIC
truncation. The CIC expands 20 bits to 32 bits and the FIR divides by
four, so one 18-bit ADC span corresponds to 2^28 FIFO counts. Deploy the FPGA
and server together to keep voltage readings consistent.

## Raw DMA capture check

Run against a freshly started signal analyzer with no other clients changing
the acquisition settings. The check temporarily enables both ADC test
patterns, switches among sum, difference and ADC0, then disables the patterns
and restores the original channel and operation. It needs no analog source.

```sh
HOST=192.168.1.100 python3 examples/alpha15/signal-analyzer/python/check_dma_freshness.py
```

Each of the 30 mode selections checks the first million returned words.
Starting with 0.1.2, `Dma.get_data` waits for the full 1,048,576-sample
transfer before returning the existing million-word slice. A failed transfer
returns a buffer filled with `INT32_MIN`, outside the 19-bit sample range.
Check for this value before masking the sample bits. The Python diagnostic
raises `RuntimeError` on this condition.
