# ALPHA15 decimator

Build with `make CFG=examples/alpha15/decimator/config.mk` and deploy to an
ALPHA15 running the V1 OS. The ADC runs at 15 MS/s. The CIC decimates by
2048 and the FIR by two, giving 3662.109375 samples/s at the FIFO.

The server accepts channel 0 or 1 for a single ADC and channel 3 for combined
input. For channel 3, operation 0 selects ADC0 minus ADC1 and operation 1
selects their sum. Use matching voltage ranges when combining channels.

Starting with 0.1.1, the 19-bit signed combination is preserved through the
CIC input, with one extra sign bit to absorb truncation at the negative rail.
The CIC expands 20 bits to 34 and the FIR has a DC gain of about
1/4. The FIFO still returns one signed 32-bit sample per word, with about
4096 counts per ADC code at DC. Filter overshoot beyond the signed 32-bit
limits saturates.

## FPGA regression

From the repository root with Vivado on the path, run

```sh
make xpr CFG=examples/alpha15/decimator/config.mk
bash examples/alpha15/decimator/tests/run.sh
```

XSim checks the generated CIC at the instrument rate and tests the FIFO
adapter independently at both signed limits. These tests do not require a board.
