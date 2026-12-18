# ALPHA250-4 four-channel DMA capture tests

## Offline checks

```sh
.venv/bin/python -m pytest examples/alpha250-4/adc-dma/tests -q
g++ -std=c++23 -Wall -Wextra -Werror -fsanitize=address,undefined \
    -Iexamples/alpha250-4/adc-dma/tests/stubs \
    examples/alpha250-4/adc-dma/tests/test_driver.cpp -o /tmp/quad-dma-driver-test
/tmp/quad-dma-driver-test
source /tools/Xilinx/2025.1/Vivado/settings64.sh
vivado -mode batch -nolog -nojournal -source examples/alpha250-4/adc-dma/tests/run_sim.tcl
```

RTL simulation covers a shared sample-zero trigger, four-channel analog-code
ordering, independent short stalls, full and partial packets, minimum records,
repeated acquisition, counter rollover, both overflow paths, stable AXIS data
under backpressure and invalid lengths. Python tests cover channel order,
partial final downloads, memmap output, data corruption, incomplete blocks,
hardware errors, timeouts and cleanup. Native C++ tests exercise the actual
driver with simulated registers, checking both SG chains at the requested
and maximum sizes, finite tails, reset timeout and descriptor errors.

Build validation and physical hardware results are reported separately.

Validation of the FPGA implementation with Vivado 2025.1 on XC7Z020-2 passed
bitstream generation and the strict routed timing check: setup slack +0.514 ns,
hold slack +0.031 ns, and all 10 bus-skew constraints met. Placed utilization
was 6,093 LUTs, 11,106 registers, 48 block RAM tiles and no DSPs. The inherited
board constraints leave 28 inputs and 9 outputs without delay constraints; these results do not
establish physical ADC timing or capture reliability. The ARM server compiled,
the RTL simulation, 17 Python tests and sanitized native C++ driver tests passed,
and full-size synthetic client downloads verified every pattern code at both
16,000,000 and 16,777,216 samples per channel.

## Hardware validation

On 2026-10-05 the instrument was uploaded to ALPHA250-4 at 192.168.1.12,
running a V1 OS image. Its reserved-memory checks passed, and the design with
OCM descriptors, write-data FIFOs and overflow draining passed the following
tests at 200 MS/s on all four channels:

| Record length per channel | Counter captures | Result |
| --- | --- | --- |
| 2 | 2 | Every code and descriptor verified |
| 8,192 | 2 | Every code and descriptor verified |
| 65,542 | 2 | Every code and descriptor verified, including the partial final packet |
| 16,000,000 | 3 | Every code and descriptor verified; 80 ms records |
| 16,777,216 | 2 | Every code and descriptor verified; full 128 MiB buffer |

One real ADC capture also completed at 16,000,000 samples per channel. It was
saved locally as `tmp/examples/alpha250-4/adc-dma/hardware-capture-200msps.npy`:
shape `(16000000, 4)`, little-endian `int16`, 128,000,000 data bytes. Every
code retained the ADC interface's two zero low bits, and all four channels
showed the connected approximately 10 MHz signal. These checks establish
successful capture and transfer for the trials above; they do not calibrate
analog accuracy or inter-channel skew. Full-record acquisition and download
took approximately 2.5–3.1 seconds, including clock settling and host checking.

The CLI bounds individual RPCs with `--timeout`, as well as its capture-status
polling loop. Overflow draining is covered by RTL simulation; the successful
hardware trials did not deliberately induce an overflow.

These hardware results precede the driver/client cleanup. That cleanup leaves
the FPGA implementation unchanged; its validation uses the offline tests and
ARM server build above.
