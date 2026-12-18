# Red Pitaya dual sine generator

Two direct digital synthesizers share a 125 MHz clock. Each output has an independent
48-bit phase increment.

Web interface at `http://<board-ip>/`.

Original STEMlab 125-14 only.

```sh
make deploy CFG=examples/red-pitaya/dual-dds/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
