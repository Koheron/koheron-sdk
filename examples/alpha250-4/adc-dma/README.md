# ALPHA250-4 four-channel DMA capture

Records four simultaneous inputs at 200 MS/s. The default capture contains
16 million samples per channel (80 ms, 128 MB). The NumPy file stores signed
16-bit ADC codes with one row per sample time and columns IN0 through IN3.

## Deploy from source

```sh
make deploy CFG=examples/alpha250-4/adc-dma/config.mk HOST=192.168.1.100
```

## Capture

`--test-pattern` substitutes FPGA counters for the ADC inputs and checks every sample.

```sh
make koheron_python
.venv/bin/python3 examples/alpha250-4/adc-dma/test.py --host 192.168.1.100 --test-pattern
.venv/bin/python3 examples/alpha250-4/adc-dma/test.py --host 192.168.1.100 --output capture.npy
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
