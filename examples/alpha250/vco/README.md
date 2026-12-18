# ALPHA250 VCO

Two voltage-controlled sine oscillators at 250 MS/s. ADC0 controls DAC0 and
ADC1 controls DAC1. Each channel has a carrier offset from 0 to 125 MHz.

For signed ADC code `a`, the frequency shift is approximately
`a × 250 MHz / (65536 × 2^gain)`. Increasing `gain` by one halves the
sensitivity. Gain 48 gives minimum sensitivity and leaves the output active.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/vco/config.mk HOST=192.168.1.100
```

## Configure DAC0

The [script](test.py) selects the onboard oscillator, a 10 MHz offset and gain 4.

```sh
make test CFG=examples/alpha250/vco/config.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
