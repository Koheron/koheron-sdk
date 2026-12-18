# ZedBoard LED blinker

Each bit of `set_leds(value)` controls one of eight LEDs. The [Python example](test.py)
counts from 0 to 254 in 10 ms steps.

Starts on boot with the V1 image.

```sh
# Optional build from source
make deploy CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

## Run the counter

```sh
make test CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
