# ALPHA250 FFT spectrum analyzer

View the frequency content of an input signal in real time. The FPGA computes a
fast Fourier transform (FFT) of successive blocks of samples. A steady tone
appears as a peak. Smaller peaks at multiples of its frequency can reveal
distortion.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
This instrument starts automatically on first boot.

You can use an external source or the built-in generator. For loopback, mute
DAC0 before connecting OUT0 to IN0. The generator uses full digital amplitude.
Check the input limit and add attenuation if needed.

## Find a tone

Open `http://<board-ip>/` in a browser.

1. Select ADC0 and start acquisition.
2. Set the source to 1 MHz. If using the built-in generator, turn phase
   modulation off and enable DAC0. Look for a peak near 1 MHz.
3. Save a reference trace and change the tone to 2 MHz. The live peak should
   move to 2 MHz while the reference peak stays at 1 MHz.
4. Mute the source before disconnecting the cable.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/fft/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test guide](tests/README.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
