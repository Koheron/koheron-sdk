# ALPHA15 signal analyzer

View the frequency content of an input signal in real time. The FPGA computes a
fast Fourier transform (FFT) of successive blocks of samples. A steady tone
appears as a peak. Smaller peaks at multiples of its frequency can reveal
distortion.

## Before you start

Use the [ALPHA15 V1.0 image](../../README.md#v10-sd-images).
This instrument starts automatically on first boot.

Choose an input range that covers the signal. To compare two inputs, select
their difference or sum and use matching ranges.

## Find a tone

Open `http://<board-ip>/` in a browser.

1. Select ADC 0 and start acquisition.
2. Apply a 1 MHz sine wave to ADC0. Look for a peak near 1 MHz.
3. Change the tone to 2 MHz. The peak should move with it.
4. Capture a reference before changing the level to compare the two spectra.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/signal-analyzer/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
