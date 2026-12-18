# Red Pitaya phase-noise analyzer

Measures phase noise on one input at a time. Each input has its own local
oscillator. The two outputs can generate phase-modulated test signals.

On the V1 image, run `phase-noise-analyzer` from `http://<board-ip>/koheron/`. Web interface at `http://<board-ip>/`.

For Gen 2, substitute the [model-specific CFG](../../README.md#red-pitaya).

```sh
# Optional build from source
make deploy CFG=examples/red-pitaya/phase-noise-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

## Loopback test

Connect OUT1 to IN1 (LV). The test applies 0.1 rad peak sinusoidal phase
modulation and checks the integrated phase power against 0.005 rad² (±5%).

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/red-pitaya/phase-noise-analyzer/test.py
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk) · [DMA memory](../../README.md#dma-memory)
