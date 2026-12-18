# ALPHA250 minimal instrument

Minimal FPGA design with ADC status registers and board drivers.
Both ADC-to-DAC routes are commented out in [block_design.tcl](block_design.tcl).
For cable testing, use [ADC/DAC BRAM](../adc-dac-bram/).

## Deploy from source

```sh
make deploy CFG=examples/alpha250/loopback/config.mk HOST=192.168.1.100
```

## Validate without hardware

```sh
make validate CFG=examples/alpha250/loopback/config.mk
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
