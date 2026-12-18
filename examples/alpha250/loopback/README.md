# ALPHA250 minimal instrument

Start a new instrument from the board’s standard ADC, clock and register setup.
The example shows where to wire a digital signal path in the FPGA.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

Leave the outputs disconnected from other equipment while experimenting. This
example provides a starting design without a measurement interface.

## Trace one input before building

1. Open [block_design.tcl](block_design.tcl). It loads the board’s
   [starting point](../../../boards/alpha250/starting_point.tcl), which
   connects the ADCs to status registers.
2. Find `adc[n_adc]` in [memory.yml](memory.yml). It defines one register
   per input. The two ADC-to-DAC routes in the block design are commented
   out, so the stock bitstream does **not** echo the input.
3. Validate the configuration from the SDK root. This step needs no board.

```sh
make validate CFG=examples/alpha250/loopback/config.mk
```

To test an actual cable with the unmodified SDK, use the
[ADC/DAC BRAM example](../adc-dac-bram/).

## Deploy a modified design

After reviewing the signal routing, build and install your version on a
V1 board. Substitute its IP address.

```sh
make deploy CFG=examples/alpha250/loopback/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
