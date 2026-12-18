# Red Pitaya FFT spectrum analyzer

View the frequency content of an input signal in real time. The FPGA computes a
fast Fourier transform (FFT) of successive blocks of samples. A steady tone
appears as a peak. Smaller peaks at multiples of its frequency can reveal
distortion.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board. This instrument starts automatically
with the default image.

The build command targets the original STEMlab 125-14. For Gen 2, use the
[selector for your model](../../README.md#red-pitaya).

Check the input range before applying a signal. Gen 2 uses nominal LV
calibration until calibrated.

## Find a tone

Open `http://<board-ip>/` in a browser.

1. Select the first input and start acquisition.
2. Apply a 1 MHz sine wave to IN1. Look for a peak near 1 MHz.
3. Change the tone to 2 MHz. The peak should move with it.
4. Capture a reference before changing the level to compare the two spectra.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
