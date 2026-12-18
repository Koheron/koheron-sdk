# ALPHA250 phase modulator

Generate two sine carriers and vary their phase independently. Use a known
modulation to check a phase detector or to identify modulation sidebands in a
spectrum.

## Before you start

Boot the [V1 image](../../README.md#v10-sd-images) for your board.

The DAC uses full digital amplitude. Measure the carrier level into the intended
load and attenuate it below the analyzer’s maximum input level.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/alpha250/phase-modulator/config.mk HOST=192.168.1.100
```

## Watch sidebands appear

Connect OUT0 to the spectrum analyzer. Center it on 10 MHz and choose
a resolution bandwidth well below 1 kHz. Run the commands one at a time
from the SDK root, observing the spectrum after each change.

```sh
make koheron_python
pm=examples/alpha250/phase-modulator/phase_modulator.py
board=192.168.1.100

# Start with a single carrier at 10 MHz.
.venv/bin/python3 "$pm" "$board" --tone

# Add sinusoidal phase modulation at 1 kHz with 30 degrees peak deviation.
.venv/bin/python3 "$pm" "$board" --modulation-hz 1000 --deviation 30

# Mute OUT0 before disconnecting.
.venv/bin/python3 "$pm" "$board" --mute
```

With modulation on, the nearest sidebands are at **9.999 MHz** and
**10.001 MHz**. Changing the modulation rate changes their spacing.
Changing the deviation changes how much power moves into the sidebands.

The same controls are available at `http://<board-ip>/`.

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
