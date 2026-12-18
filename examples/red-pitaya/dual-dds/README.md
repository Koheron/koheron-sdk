# Red Pitaya dual sine generator

Generates a sine wave on each output. Two direct digital synthesizers
share a 125 MHz clock and have independent 48-bit phase increments.

Web interface at `http://<board-ip>/`.

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/dual-dds/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
