# ALPHA250-4 FFT spectrum analyzer

Displays a 4,096-point FFT of one input. ADC0/1 share one FFT engine and
ADC2/3 share the other. Reference traces retain the channel, sample rate and window.

Starts on boot with the [V1.0 image](../../README.md#v10-sd-images). Web interface at `http://<board-ip>/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha250-4/fft/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk)
