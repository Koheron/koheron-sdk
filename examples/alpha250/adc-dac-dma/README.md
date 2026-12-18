# ALPHA250 ADC/DAC with DMA

Plays a waveform from board RAM and records one ADC at a time. Direct memory
access (DMA) transfers samples between RAM and the converters. The DAC and
ADC buffers each occupy 64 MiB.

On the V1 image, run `adc-dac-dma` from `http://<board-ip>/koheron/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Alignment test

Connect DAC0 to ADC0 and DAC1 to ADC1. The script drives both outputs and
checks for a constant delay across 300 starts per input.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/adc-dac-dma/validate_alignment.py
```

[Design](DESIGN.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
