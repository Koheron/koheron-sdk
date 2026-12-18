# ALPHA250-4 FFT spectrum analyzer

Displays a 4,096-point FFT of one of four RF inputs. ADC0 and ADC1 share the
first FFT engine. ADC2 and ADC3 share the second. Reference traces retain the
original channel, sample rate and window.

Starts by default on the [V1.0 image](../../README.md#v10-sd-images). Web interface at `http://<board-ip>/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250-4/fft/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk)
