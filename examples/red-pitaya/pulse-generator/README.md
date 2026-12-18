# Red Pitaya pulse generator

Plays programmable pulses on both outputs and records the ADC samples
during each pulse. The FIFO omits the gaps between pulses.

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/pulse-generator/stemlab-125-14.mk HOST=192.168.1.100
```

## Loopback plot

Connect OUT1 to IN1. Both outputs generate Gaussian pulses at 1 kHz and
60% of digital full scale. Each plot contains 64 windows of 128 samples.

```sh
make test CFG=examples/red-pitaya/pulse-generator/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
