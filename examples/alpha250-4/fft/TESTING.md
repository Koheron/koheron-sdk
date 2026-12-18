# ALPHA250-4 FFT spectrum analyzer tests

## Host checks

```sh
bash web/tests/run.sh fft
```

`tests/test_workspace.cjs` mounts the real templates, decoder and shared
workspace with simulated board I/O. It checks startup, four-input command and
engine mapping, selected-pair frequency/voltage conversions, binary tuple
layout, settings changes, in-flight replies, references, pause, history,
CSV/PNG exports, precision readbacks, connection failure and teardown.

Host checks and web builds do not validate numerical calibration, acquisition
on a board or FPGA timing; those need separate hardware/build validation.

The shared [reference controls](../../alpha250/fft/DESIGN.md)
keep up to eight named captures with individual visibility and removal.
Save all / Load preserve the collection and acquisition settings in a
JSON file for later comparisons. Save before closing or reloading the page.
