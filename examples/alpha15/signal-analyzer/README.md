# ALPHA15 signal analyzer

Find a tone on either input, then see how much of it the two inputs share.
The analyzer combines two filtered, lower-rate measurements with a fast
Fourier transform (FFT) of the 15 MS/s stream. This lets you inspect slow
drift and higher-frequency tones on the same plot.

## Before you start

Use the [ALPHA15 V1.0 image](../../README.md#v10-sd-images).
This instrument starts automatically on first boot.

Choose an input range that covers the signal. To compare two inputs, select
their difference or sum and use matching ranges.

## See a shared tone cancel

Use an external source. The signal analyzer has no built-in RF generator.
With a single cable you can stop after step 2.

1. Feed a 1 MHz sine wave into ADC0. Open `http://<board-ip>/` and select ADC 0.
2. Find the peak near 1 MHz and capture a reference. Move the tone to 2 MHz.
   The reference should stay at 1 MHz.
3. Split the source into ADC0 and ADC1 with equal-length cables. Use matching
   input ranges. Check that the peak has a similar height on each input.
4. Select the difference. The shared peak should fall. Select the sum and it
   should rise. If cancellation is poor, compare the two levels and cable delays.

For a tone, select **dBV**. To compare broadband noise across frequency bands,
use **nV/√Hz**. The low-frequency part takes longer to refresh.

For a trace of samples over time, use [block RAM](../adc-dac-bram/) instead.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha15/signal-analyzer/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
