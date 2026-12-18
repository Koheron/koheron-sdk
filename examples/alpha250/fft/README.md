# ALPHA250 FFT spectrum analyzer

Real-time spectrum analyzer for ADC0 or ADC1. The FPGA computes an 8,192-point
FFT. The web interface displays the spectrum, spectrogram or level distribution.

| Sample rate | Frequency span | Bin spacing |
| --- | --- | --- |
| 200 MS/s | 0–100 MHz | 24.41 kHz |
| 250 MS/s | 0–125 MHz | 30.52 kHz |

The two DACs generate independent sine waves with optional phase modulation.

Starts by default on the [V1.0 image](../../README.md#v10-sd-images). Web interface at `http://<board-ip>/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/fft/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Tests](tests/README.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk)
