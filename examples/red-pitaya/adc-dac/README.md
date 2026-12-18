# Red Pitaya single ADC readings

Reads both ADCs as a pair of raw codes. The [Python client](test.py) also
exposes `set_dac(value, channel)` for setting a constant output.

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

## Read both inputs

```sh
make test CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
