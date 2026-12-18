# ALPHA15 ADC0 recorder tests

## Throughput and checks

At 15 MS/s the PC must receive and save 60 MB/s. The FPGA's 16 MiB ring holds
about 0.28 seconds. If the DMA ring fills, an ADC conversion meets
backpressure, or a descriptor is short, the recorder reports an error.

The 14-bit number increments on every ADC conversion, even if that conversion
cannot enter the DMA stream. `verify_sequence.py` checks every adjacent pair,
including batch boundaries and disk-ring wrap. A loss of a multiple of 16,384
samples could evade the tag check, so the hardware error checks must also
remain clear.

On the tested ALPHA15 and PC, a 60-second loopback recording saved
3,586,129,920 bytes at 59.8 MB/s. All 896,532,480 saved samples passed the
sequence check, with no hardware error. A 75-second ring run received
4,494,196,736 bytes, retained the latest 3,600,809,984 bytes, and passed the
sequence check across the wrap for all 900,202,496 retained samples. Verify
longer recordings on the intended PC and disk.
