# ALPHA250 phase modulator

Generates two independent phase-modulated carriers at 250 MS/s.
Each DAC runs at full digital amplitude. The deviation setting controls
phase in degrees.

Web interface at `http://<board-ip>/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/phase-modulator/config.mk HOST=192.168.1.100
```

## Python control

OUT0 generates a 10 MHz carrier with 1 kHz sinusoidal
modulation and 30° peak deviation. Use `--mute` to disable OUT0.

```sh
make koheron_python
pm=examples/alpha250/phase-modulator/phase_modulator.py
.venv/bin/python3 "$pm" 192.168.1.100 --carrier-hz 10000000 --modulation-hz 1000 --deviation 30
.venv/bin/python3 "$pm" 192.168.1.100 --mute
```

[Design](DESIGN.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
