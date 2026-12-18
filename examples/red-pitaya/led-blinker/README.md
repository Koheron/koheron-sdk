# Red Pitaya LED blinker

Controls eight LEDs from Python. Each bit of `set_leds(value)` sets one LED.
The [example](test.py) writes values 0 through 254 at 10 ms intervals.

[Gen 2 selectors](../../README.md#red-pitaya) are also available.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

## Run the counter

```sh
make test CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
