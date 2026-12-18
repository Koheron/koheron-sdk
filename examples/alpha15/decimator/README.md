# ALPHA15 decimator

Filters the 15 MS/s ADC stream and reduces the sample rate by 4,096 to
3,662.11 samples/s. The FIFO returns signed 32-bit samples from ADC0, ADC1,
their sum or their difference.

## Deploy from source

```sh
make deploy CFG=examples/alpha15/decimator/config.mk HOST=192.168.1.100
```

## Plot filtered samples

```sh
make test CFG=examples/alpha15/decimator/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
