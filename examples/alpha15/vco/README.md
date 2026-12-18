# ALPHA15 voltage-controlled oscillator

Two voltage-controlled oscillators. Each ADC controls the frequency of its
corresponding DAC. Increasing the gain setting by one halves the sensitivity.

## Deploy from source

```sh
make deploy CFG=examples/alpha15/vco/config.mk HOST=192.168.1.100
```

## Configure DAC0

The [script](test.py) sets a 10 MHz offset and gain 4. It requires a 10 MHz
external reference. For the onboard oscillator, change `set_reference_clock(0)`
to `set_reference_clock(2)`. The output stays active after the script exits.

```sh
make test CFG=examples/alpha15/vco/config.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
