# ALPHA250 phase-noise analyzer

Measures phase noise versus carrier offset. The FPGA mixes each input with
a digital oscillator. The server computes overlapping 32,768-sample FFTs.

The ADCs support 200 and 250 MS/s. Both DACs can generate phase-modulated
carriers independently of the measurement oscillators.

On the V1 image, run `phase-noise-analyzer` from `http://<board-ip>/koheron/`. Web interface at `http://<board-ip>/`.

```sh
# Optional build from source
make deploy CFG=examples/alpha250/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [Tests](tests/README.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
