# Red Pitaya decimator

Filters IN1 and reduces the 125 MS/s input rate by 512 to 244.14 kS/s.
Each FIFO block contains 8,192 samples (33.55 ms).

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

## Plot filtered samples

```sh
make test CFG=examples/red-pitaya/decimator/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
