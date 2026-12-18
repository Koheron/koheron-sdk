# Red Pitaya decimator

Reduce the sample rate of IN1 in the FPGA before sending samples to the
computer. Filtering before downsampling reduces aliasing and makes slower
signals easier to inspect.

## Before you start

Use a [V1 image](../../../os/README.md#flashing-an-existing-image) for the original STEMlab 125-14.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

## View the filtered input

Apply a 1 kHz sine wave to IN1 within the selected input range. The Python example plots blocks of
filtered samples and prints the number of words waiting in the FIFO. Press
Ctrl+C to stop.

```sh
make test CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

Read [how the CIC filter
works](https://www.koheron.com/blog/2016/10/03/decimator-cic-filter).

## Read the sample axis

The two filters divide 125 MS/s by 256 and then by 2. Each output sample
therefore spans **4.096 µs**. A block of 8,192 samples covers about 33.6 ms.
At 1 kHz you should see about 34 periods across the plot.
The number printed in the terminal is the FIFO occupancy, not the frequency.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
