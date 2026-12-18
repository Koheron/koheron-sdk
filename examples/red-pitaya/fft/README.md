# Red Pitaya FFT spectrum analyzer

Spectrum analyzer with a 2,048-point FFT at 125 MS/s (61.04 kHz bin spacing).
The two outputs generate sine waves with optional phase modulation.
Gen 2 uses nominal LV input calibration until calibrated.

Starts by default on the V1 image. Web interface at `http://<board-ip>/`.

[Gen 2 selectors](../../README.md#red-pitaya) are also available.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
