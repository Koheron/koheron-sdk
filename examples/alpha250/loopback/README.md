# ALPHA250 minimal instrument

Start a new instrument from the board’s standard ADC, clock and register setup.
The example shows where to wire a digital signal path in the FPGA.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

Leave the outputs disconnected from other equipment while experimenting. This
example provides a starting design without a measurement interface.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/loopback/config.mk HOST=192.168.1.100
```

## Inspect the signal path

Open the [block design](block_design.tcl). Both ADC-to-DAC connections are
commented out, so the stock design does not echo the input. To experiment with a
direct path, review the board connections, enable the desired route in the Tcl
file and rebuild.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
