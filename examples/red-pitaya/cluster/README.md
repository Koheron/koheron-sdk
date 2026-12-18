# Red Pitaya four-board synchronization

Synchronizes four STEMlab boards. The first board supplies the clock to the
other three through the [wired chain](https://www.koheron.com/blog/2016/11/29/red-pitaya-cluster).

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/cluster/stemlab-125-14.mk HOST=192.168.1.100
```

## Phase sweep

Deploy to each board first. List addresses in chain order, clock source first.
The script configures all four outputs and steps the second board’s phase.

```sh
make test CFG=examples/red-pitaya/cluster/stemlab-125-14.mk HOST=rp1.local,rp2.local,rp3.local,rp4.local
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk) · [Wiring](https://www.koheron.com/blog/2016/11/29/red-pitaya-cluster)
