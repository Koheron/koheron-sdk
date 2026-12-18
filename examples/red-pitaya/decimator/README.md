# Red Pitaya decimator

Reduce the sample rate of IN1 in the FPGA before sending samples to the
computer. Filtering before downsampling reduces aliasing and makes slower
signals easier to inspect.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

## View the filtered input

Apply a slow signal within the input range. The Python example plots blocks of
filtered samples and prints the number of words waiting in the FIFO. Press
Ctrl+C to stop.

```sh
make test CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

Read [how the CIC filter
works](https://www.koheron.com/blog/2016/10/03/decimator-cic-filter).

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
