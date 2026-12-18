# ALPHA250 chirp response measurement

Measure how a cable changes magnitude and phase across frequency. DAC0 sweeps a
sine wave from low to high frequency while ADC0 captures 67,108,864 samples.
Python compares the recording with the calculated sweep.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

Connect OUT0 directly to IN0 with 50 Ω coax. The script drives the DAC at full
digital amplitude. Allow about 2 GiB of free computer memory.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/adc-dma-chirp/config.mk HOST=192.168.1.100
```

## Measure a cable

The script takes one capture at 250 MS/s and plots magnitude and phase against
frequency. A simple cable delay appears as a phase slope. Check for clipping
before interpreting the result.

```sh
make test CFG=examples/alpha250/adc-dma-chirp/config.mk HOST=192.168.1.100
```

## Read the phase plot

The default sweep goes from 500 Hz to 110 MHz in 250 ms. The host plots
phase between −180° and +180°. A jump between those limits is a wrap.
For a path dominated by a constant delay, one full turn every 20 MHz
corresponds to about 50 ns of delay.

This measurement includes the converters and cable. To remove the direct
path response before measuring a filter, use the
[vector network analyzer](../vector-network-analyzer/).

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
