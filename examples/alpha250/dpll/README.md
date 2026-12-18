# ALPHA250 digital phase-locked loops

Each of two 250 MS/s loops compares an ADC input with a reference
oscillator and sends the filtered phase error to a DAC.
Each loop has four integrators, signed gains and a phase-noise monitor.

A gain of 0 dB means unity. Set the sign to zero to disable a gain.
Routing and integrator changes take effect immediately.

Web interface at `http://<board-ip>/`.

```sh
make deploy CFG=examples/alpha250/dpll/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
