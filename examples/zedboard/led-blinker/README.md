# ZedBoard LED blinker

Control the board LEDs from Python. This is a simple way to check that the
board, network connection and instrument server work together before connecting
external equipment.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board. This instrument starts automatically
with the default image.

No external wiring is needed.

## Run the LED counter

The script prints `42` from the server and then writes increasing values to the
LEDs. Watch for the binary counting pattern. The lower bits change fastest.

From the SDK root, substitute your board’s address.

```sh
make test CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/zedboard/led-blinker/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
