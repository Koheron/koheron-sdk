# ALPHA250 phase modulator

Generate two sine carriers and vary their phase independently. Use a known
modulation to check a phase detector or to identify modulation sidebands in a
spectrum.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

The generator uses full digital amplitude. Check your receiver’s input limit and
add attenuation as needed.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/phase-modulator/config.mk HOST=192.168.1.100
```

## Generate a modulated tone

Use the generator controls at `http://<board-ip>/` or run the commands below.

Connect OUT0 to a suitable spectrum analyzer. The first command generates a 10
MHz carrier with sinusoidal phase modulation at 1 kHz and ±30° deviation. Look
for sidebands spaced 1 kHz apart. Run the second command to mute OUT0.

```sh
make koheron_python
.venv/bin/python3 examples/alpha250/phase-modulator/phase_modulator.py 192.168.1.100
.venv/bin/python3 examples/alpha250/phase-modulator/phase_modulator.py 192.168.1.100 --mute
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
