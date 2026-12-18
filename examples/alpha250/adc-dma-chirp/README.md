# ALPHA250 chirp response measurement

Measures the magnitude and phase response from OUT0 to IN0. DAC0 generates
a logarithmic sweep from 500 Hz to 110 MHz in 250 ms. ADC0 captures
64 Mi samples at 250 MS/s. Python reconstructs the reference and plots
the response, including the converters and cable.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/adc-dma-chirp/config.mk HOST=192.168.1.100
```

## Measure a cable

Connect OUT0 to IN0 with 50 Ω coax. The script drives OUT0 at full digital
amplitude and requires about 2 GiB of free host memory.

```sh
make test CFG=examples/alpha250/adc-dma-chirp/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
