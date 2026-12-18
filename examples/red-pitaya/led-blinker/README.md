# Red Pitaya LED blinker

Each bit of `set_leds(value)` controls one of eight LEDs. The [Python example](test.py)
counts from 0 to 254 in 10 ms steps.

For Gen 2, substitute the [model-specific CFG](../../README.md#red-pitaya).

```sh
make deploy CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

## Run the counter

```sh
make test CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
