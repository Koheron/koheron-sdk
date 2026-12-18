# ALPHA250 phase-noise analyzer

Measure small changes in the phase of a carrier. The analyzer compares the
input with a local oscillator and computes the spectrum of the phase error.
A 10 MHz carrier with a phase change that repeats every millisecond gives a
line at **1 kHz offset**. Use [FFT](../fft/) to find the carrier itself.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`phase-noise-analyzer` under **Installed instruments**.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.

## Make a line appear at 1 kHz

Use one coaxial cable. The DAC runs at full digital amplitude. **The modulation
depth controls phase in degrees**, so reducing it will not reduce the carrier
level. Check the input limit and add attenuation as needed.

1. Open `http://<board-ip>/`. With DAC0 muted, connect OUT0 to IN0.
2. Select ADC0 and RF mode. Set **Local Oscillator** to 10 MHz.
3. In **DAC signal generator**, set DAC0 to 10 MHz with phase modulation
   off. Enable the output. Check the carrier level and save a reference trace.
4. Enable sine phase modulation at 1 kHz with 1° deviation. Look for a new
   line near 1 kHz. Change the modulation rate to 2 kHz. The line should
   move to the new offset.
5. Turn modulation off to check that the line disappears, then mute DAC0.

If the line is missing, check that the acquisition bandwidth covers both
offsets. A loopback shares the board clock. It verifies the measurement path
but cannot tell you the noise of an independent oscillator.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [Test guide](tests/README.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
