# Red Pitaya dual sine generator

Generate a separate sine wave on each output. Each direct digital synthesizer
(DDS) advances its phase by a programmable amount on every clock cycle, which
sets the output frequency.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

Connect the outputs to suitable oscilloscope inputs. Check the input ratings and
attenuation before enabling the instrument.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/dual-dds/stemlab-125-14.mk HOST=192.168.1.100
```

## Compare the outputs

Open `http://<board-ip>/` in a browser.

1. Set the first frequency to 1 MHz and the second to 2 MHz.
2. Compare the periods on an oscilloscope. Two cycles on OUT2 should fit into
   one cycle on OUT1.
3. Set both frequencies to 1 MHz and compare the periods again.

## Watch the phase drift

Trigger the oscilloscope on OUT1. Leave OUT1 at 1 MHz and set OUT2 to
1,000,001 Hz. The second trace should move through one complete cycle
relative to the first each second. The drift rate is the difference
between the frequencies.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
