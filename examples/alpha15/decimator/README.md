# ALPHA15 decimator

Measure slow signals without transferring all 15 million input samples per
second. Two filters reduce the bandwidth and deliver about 3,662 samples per
second to the computer.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/decimator/config.mk HOST=192.168.1.100
```

## View a slow signal

Apply a low-frequency sine wave, such as 100 Hz, to ADC0. The Python example
reads two blocks of 8,192 samples and plots the filtered waveform. A 100 Hz tone
spans about 37 output samples per cycle.

```sh
make test CFG=examples/alpha15/decimator/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
