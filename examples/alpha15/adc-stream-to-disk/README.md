# ALPHA15 ADC0 recorder

Streams ADC0 at 15 MS/s over TCP to a host file (60 MB/s). Each 32-bit word
contains an 18-bit ADC code and a 14-bit sequence counter for detecting gaps.
The recorder supports [fixed-size rolling files](DESIGN.md#keep-the-latest-60-seconds-on-disk).

## Deploy from source

```sh
make deploy CFG=examples/alpha15/adc-stream-to-disk/config.mk HOST=192.168.1.100
```

## Record one second and check continuity

```sh
make koheron_python
.venv/bin/python3 examples/alpha15/adc-stream-to-disk/record.py 192.168.1.100 capture.raw --seconds 1
.venv/bin/python3 examples/alpha15/adc-stream-to-disk/verify_sequence.py capture.raw
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](config.mk)
