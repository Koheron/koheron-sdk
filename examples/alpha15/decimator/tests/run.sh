#!/usr/bin/env bash
set -euo pipefail

tests=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$tests/../../../.." && pwd)
ip="$root/tmp/examples/alpha15/decimator/fpga/decimator.gen/sources_1/bd/system/ip"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
xvlog -sv "$tests/../decimator_fifo.v" "$tests/test_fifo.sv" "$tests/test_cic.sv"
xelab test_fifo -s fifo
xsim fifo -runall | tee fifo.log
grep -q '^PASS FIFO' fifo.log

wrapper="$ip/system_cic_0/sim/system_cic_0.vhd"
library=$(sed -nE 's/^LIBRARY (cic_compiler_v[0-9_]+);.*/\1/p' "$wrapper")
xvhdl "$wrapper"
xelab -L "$library" test_cic -s cic
xsim cic -runall | tee cic.log
grep -q '^PASS CIC' cic.log
