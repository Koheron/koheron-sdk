# ALPHA250 vector network analyzer tests

## Verification

Build checks with Vivado 2026.1 and the SDK GCC 15 ARM builder: routed setup
slack **+0.030921 ns**, hold slack **+0.047078 ns**, and all eight bus-skew
constraints passed. Setup margin is narrow. Inherited board constraints leave
14 inputs and 25 outputs without delay constraints. ARM C++23, TypeScript,
WebAssembly and instrument configuration checks passed.

Shared numerical, RTL and real Chromium checks are documented in the
[shared VNA README](../../../web/vector-network-analyzer/README.md).

**ALPHA250 hardware validation remains to be performed.** Check a direct thru,
known attenuator/filter, cable delay, repeatability and level dependence against
an independent instrument before relying on numerical RF accuracy.
