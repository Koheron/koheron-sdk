# ZedBoard LED blinker

Controls eight LEDs from Python. Each bit of `set_leds(value)` sets one LED.
The [example](test.py) writes values 0 through 254 at 10 ms intervals.

Starts by default on the V1 image.

## Deploy from source

```sh
make deploy CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

## Run the counter

```sh
make test CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
