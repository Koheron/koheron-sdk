# ALPHA250 FFT spectrum analyzer

Use the built-in generator and one coaxial cable to check the frequency
and harmonics of a sine wave. The FPGA turns each block of 8,192 samples into
a spectrum. A peak that follows the generator comes from the signal path.
A peak that stays put is worth checking with the generator muted.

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

## Why is the peak slightly off frequency?

At 250 MS/s the frequency bins are about 30.5 kHz apart. A 1 MHz sine wave
falls between bins 32 and 33. To put the tone exactly on bin 32, set the
generator to **976.5625 kHz** at 250 MS/s. At 200 MS/s the same bin is
**781.25 kHz**.

To inspect modulation just 1 kHz away from a carrier, switch to the
[phase-noise analyzer](../phase-noise-analyzer/).

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250/fft/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test guide](tests/README.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
