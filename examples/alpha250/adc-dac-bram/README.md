# ALPHA250 ADC/DAC with block RAM

Plays two DAC waveforms and captures both ADCs in FPGA block RAM.
Each input holds 65,536 samples (262 µs at 250 MS/s or 328 µs at 200 MS/s).

On the V1 image, run `adc-dac-bram` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha250/adc-dac-bram/config.mk HOST=192.168.1.100
```

## Loopback test

Connect DAC0 to ADC0 and DAC1 to ADC1. The script drives both outputs
and saves residual outlier counts in `tmp/tests/alpha250-bram/results.json`.

```sh
make koheron_python
mkdir -p tmp/tests
HOST=192.168.1.100 LOOPBACK_OUTPUT=tmp/tests/alpha250-bram \
  .venv/bin/python3 examples/alpha250/adc-dac-bram/validate_loopback.py
```

[Design](DESIGN.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
