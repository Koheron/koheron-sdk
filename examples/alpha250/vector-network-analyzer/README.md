# ALPHA250 vector network analyzer

Measures forward transmission from 1 kHz to 100 MHz using a swept sine wave.
The browser displays magnitude, phase and group delay.

For thru calibration, connect OUT0 to IN0 with the measurement cables and select
**Record thru → Acquire thru**. Insert the device and select **Run sweep**.
Recalibrate after changing cables or sweep settings.

Web interface at `http://<board-ip>/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/vector-network-analyzer/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
