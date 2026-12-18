# Red Pitaya waveform loopback

Plays two periodic waveforms and captures both inputs in FPGA block RAM.
Each channel holds 16,384 samples at 125 MS/s (131.072 µs).

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/adc-dac-bram/stemlab-125-14.mk HOST=192.168.1.100
```

## Loopback plot

Connect OUT1 to IN1 and OUT2 to IN2. The script drives both outputs at 99%
of digital full scale with a quarter-cycle phase difference.

```sh
make test CFG=examples/red-pitaya/adc-dac-bram/stemlab-125-14.mk HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
