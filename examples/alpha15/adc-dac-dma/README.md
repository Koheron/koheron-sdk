# ALPHA15 ADC/DAC with DMA

Both DACs play the same waveform. The ADC records one input, the sum or
the difference. Playback and capture start separately.

| Path | Sample rate | Buffer | Duration |
| --- | --- | --- | --- |
| DAC | 240 MS/s | 8,388,608 samples | 35 ms |
| ADC | 15 MS/s | 4,194,304 samples | 280 ms |

On the V1 image, run `adc-dac-dma` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha15/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Loopback test

Connect DAC0 to ADC0 and DAC1 to ADC1 with matching cables. The test drives
both outputs, selects the 2.048 V range and checks all four input selections.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha15/adc-dac-dma/loopback.py
```

[Design](DESIGN.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
