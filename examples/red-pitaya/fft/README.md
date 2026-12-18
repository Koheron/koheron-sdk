# Red Pitaya FFT spectrum analyzer

Computes a 2,048-point FFT at 125 MS/s (61.04 kHz bin spacing).
The two outputs generate sine waves with optional phase modulation.
Gen 2 defaults to nominal LV calibration.

Starts on boot with the V1 image. Web interface at `http://<board-ip>/`.

For Gen 2, substitute the [model-specific CFG](../../README.md#red-pitaya).

```sh
# Optional build from source
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
