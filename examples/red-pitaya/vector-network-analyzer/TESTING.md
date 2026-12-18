# Red Pitaya vector network analyzer tests

## Verification

Build checks with Vivado 2026.1 and the SDK GCC 15 ARM builder: routed setup
slack **+0.180235 ns**, hold slack **+0.010958 ns**, and all specified timing
constraints met. Both board packages, the ARM C++23 server, TypeScript assets
and WebAssembly processor built successfully. Shared numerical, RTL, socket
and real Chromium checks are documented in the
[shared VNA README](../../../web/vector-network-analyzer/README.md).
Browser checks cover calibration, references, exports, cancellation, stable
Y axes and workspace geometry at twelve viewport sizes from 320 to 1440 px.

Hardware checks on `192.168.1.84` with its V1 OS:

- Full capture, 128 MiB download and browser processing completed at −30 dBFS,
  returning 2001 points over 1 kHz–50 MHz. Adaptive captures also completed.
- Auto/100 ms returned 1993 distinct bins from 2001 requested points, downloading
  32 MiB. Cached sweeps took approximately **1.02–1.11 s**, with download around
  **0.60 s** and response processing around **0.26–0.36 s**. A fresh worker took
  approximately **1.40 s**. These timings depend on the host and network.
- Repeat sweeps retained plot geometry, Y limits and ticks while traces fit.
  Stationary hover readings matched the latest marker values. Expanding notes
  left both plot rectangles unchanged.
- Cancellation retained the completed response and timing; the next sweep
  succeeded. Saved references and display settings survived installation.
- Batched reads matched the single-block API; invalid counts, out-of-range
  reads and stale/released tokens were rejected. The connected setup clipped
  at −20 dBFS and correctly rejected the sweep.

These are functional acquisition and timing checks. **Hardware thru calibration
and RF accuracy remain unvalidated.** Compare a direct thru, known attenuator/
filter and cable delay against an independent instrument before relying on
numerical RF accuracy. The acquisition driver preserves the boot-time OCM
mappings when enabling its high descriptor bank; replacing the whole mapping
register can hang Linux.

Run the shared numerical and board profile checks with:

```sh
VIVADO_VERSION=2026.1 bash web/vector-network-analyzer/tests/run.sh --red-pitaya
```
