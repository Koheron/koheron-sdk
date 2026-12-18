# Red Pitaya FFT spectrum analyzer

View the spectrum of an input or check the built-in generator with a loopback
cable. The FPGA processes 2,048 samples at 125 MS/s. A tone that completes
a whole number of cycles in those samples lands exactly on a frequency bin.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board. This instrument starts automatically
with the default image.

The build command targets the original STEMlab 125-14. For Gen 2, use the
[selector for your model](../../README.md#red-pitaya).

Check the input range before applying a signal. Gen 2 uses nominal LV
calibration until calibrated.

## Find two known FFT bins

1. Open `http://<board-ip>/`. Mute OUT1, check the LV input range and output
   level, then connect OUT1 to IN1 with suitable attenuation.
2. Select the first input. Set the first generator to **7.8125 MHz** with
   phase modulation off and enable it. Look for the peak at bin 128.
3. Double the frequency to **15.625 MHz**. The peak moves to bin 256.
4. Mute the output before disconnecting the cable.

The bin number is the tone frequency divided by `125 MHz / 2048`. If you see
a strong series of harmonics, check for clipping by reducing the input level
with an attenuator.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
