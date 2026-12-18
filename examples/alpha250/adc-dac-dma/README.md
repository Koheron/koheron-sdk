# ALPHA250 ADC/DAC with DMA

Plays a waveform from RAM and records one ADC at a time. Playback and
capture each use a 64 MiB buffer.

On the V1 image, run `adc-dac-dma` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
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
