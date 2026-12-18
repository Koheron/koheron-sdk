# ALPHA15 signal analyzer

Measures the spectrum of ADC0, ADC1, their sum or their difference at 15 MS/s.
Two decimated bands extend the FFT down to low frequencies. The display supports
dBV, dBV/√Hz and nV/√Hz.

Sum and difference require matching input ranges (2 V or 8 V).

Starts on boot with the [V1.0 image](../../README.md#v10-sd-images). Web interface at `http://<board-ip>/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha15/signal-analyzer/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk)
