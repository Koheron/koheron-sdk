# ALPHA15 ADC/DAC with block RAM

Plays two DAC waveforms and captures both ADCs in FPGA block RAM.
Each input holds 32,768 samples at 15 MS/s (2.18 ms). Each
`get_adc(channel)` call triggers a new acquisition.

On the V1 image, run `adc-dac-bram` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha15/adc-dac-bram/config.mk HOST=192.168.1.100
```

## Loopback test

Connect DAC0 to ADC0 and DAC1 to ADC1. The script drives both outputs
and saves residual outlier counts in `tmp/tests/alpha15-bram/results.json`.

```sh
make koheron_python
mkdir -p tmp/tests
HOST=192.168.1.100 LOOPBACK_OUTPUT=tmp/tests/alpha15-bram \
  .venv/bin/python3 examples/alpha15/adc-dac-bram/validate_loopback.py
```

[Design](DESIGN.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
