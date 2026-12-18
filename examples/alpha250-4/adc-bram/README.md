# ALPHA250-4 four-channel block RAM capture

Captures all four inputs on one trigger. Each channel holds 65,536 samples
(262 µs at 250 MS/s). In [Python](adc_bram.py), `get_adc(0)` reads IN0 and
IN1, and `get_adc(1)` reads IN2 and IN3.

On the V1 image, run `adc-bram` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

## Plot all four channels

The [example](test.py) selects an external 10 MHz reference. For the onboard
oscillator, change `driver.set_reference_clock(0)` to `driver.set_reference_clock(2)`.

```sh
make test CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
