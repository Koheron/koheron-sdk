# Red Pitaya single ADC readings

Reads both raw ADC codes together. The [Python client](test.py) sets a
constant output with `set_dac(value, channel)`.

Original STEMlab 125-14 only.

```sh
make deploy CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

## Read both inputs

```sh
make test CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
