# Red Pitaya pulse generator

Generate repeated Gaussian pulses and record the response on the ADC inputs. The
FPGA plays a stored waveform at a programmable interval, so you can compare
successive pulses.

## Before you start

Use a [V1 image](../../../os/README.md#flashing-an-existing-image) for the original STEMlab 125-14.

The script drives both outputs at 60% of digital full scale. Leave OUT2
disconnected. Verify that OUT1 fits the selected IN1 range before connecting them.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/red-pitaya/pulse-generator/stemlab-125-14.mk HOST=192.168.1.100
```

## View a pulse

The script plots the first input in raw ADC codes. Look for a recurring rounded
peak. Press Ctrl+C to stop the plot. The generator can continue running after
the script exits.

```sh
make test CFG=examples/red-pitaya/pulse-generator/stemlab-125-14.mk HOST=192.168.1.100
```

See the [pulse generator
walkthrough](https://www.koheron.com/blog/2016/10/13/pulse-generator).

## Read the pulse spacing

The generator fires 1,000 times per second. The plot joins **64 windows of
128 samples** each. The horizontal axis counts samples collected around
each pulse, skipping the idle time in between. Two pulses 128 plotted
samples apart are therefore still 1 ms apart in real time.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
