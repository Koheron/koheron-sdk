# ALPHA250 vector network analyzer

Measure forward transmission through a cable or filter from 1 kHz up to 100 MHz.
A swept sine wave probes many frequencies in one capture. A direct cable
measurement provides the reference for magnitude and phase.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first. Check the device and receiver limits. The
level in dBFS describes digital amplitude, not calibrated power.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/vector-network-analyzer/config.mk HOST=192.168.1.100
```

## Measure a filter

Open `http://<board-ip>/` in a browser.

1. Set a low source level. Connect OUT0 directly to IN0 with the measurement
   cables.
2. Select **Record thru** and then **Acquire thru**. This records the cables and
   converters as the baseline.
3. Insert the filter without changing cables or settings. Select **Run sweep**.
4. Compare the passband and stopband on the magnitude plot. Use the phase and
   group delay plots to examine timing.

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
