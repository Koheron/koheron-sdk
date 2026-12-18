# Red Pitaya LED blinker

Control the board LEDs from Python. This is a simple way to check that the
board, network connection and instrument server work together before connecting
external equipment.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14. For Gen 2, replace
`stemlab-125-14.mk` with the [selector for your model](../../README.md#red-pitaya).

No external wiring is needed.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

## Run the LED counter

The script prints `42` from the server and then writes increasing values to the
LEDs. Watch for the binary counting pattern. The lower bits change fastest.

```sh
make test CFG=examples/red-pitaya/led-blinker/stemlab-125-14.mk HOST=192.168.1.100
```

## Slow down the counter

The [script](test.py) changes the LED pattern every 10 ms. If the lowest
bits look continuously lit, change `time.sleep(0.01)` to `time.sleep(0.1)`
and run the same command again. Only the Python client changes, so you can
leave the FPGA running.

## Reference

- [Minimal instrument walkthrough](https://www.koheron.com/software-development-kit/documentation/examples/minimal-instrument)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
