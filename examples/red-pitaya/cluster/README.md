# Red Pitaya four-board synchronization

Distribute a common clock and triggers across four boards. The first board
supplies the clock. The example gradually changes the second board’s phase so
you can observe the relative shift.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

Follow the [cluster wiring
guide](https://www.koheron.com/blog/2016/11/29/red-pitaya-cluster). The script
changes clock, trigger and output settings on every board.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/cluster/stemlab-125-14.mk HOST=192.168.1.100
```

## Compare two boards

Repeat the deployment for each board first. Substitute four distinct addresses
below in physical chain order, clock source first. Compare the first two outputs
on an oscilloscope as the script prints the phase step number.

```sh
make test CFG=examples/red-pitaya/cluster/stemlab-125-14.mk HOST=rp1.local,rp2.local,rp3.local,rp4.local
```

## What the counter means

The first board keeps its crystal clock. The other three select the clock
from the chain. The script requests 10,000 phase steps on the **second**
board and prints the step index. That number counts commands. Verify the
relative shift on the oscilloscope by triggering on the first board.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
