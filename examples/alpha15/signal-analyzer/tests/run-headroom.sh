#!/usr/bin/env bash
set -euo pipefail

tests=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$tests/../../../.." && pwd)
ip="$root/tmp/examples/alpha15/signal-analyzer/fpga/signal-analyzer.gen/sources_1/bd/system/ip"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
cp "$ip"/system_fir_0/*.mif .
wrappers=("$ip"/system_{cic,fir}_0/sim/*.vhd)
xvhdl "${wrappers[@]}"
xvlog -sv "$tests/test_headroom.sv"
mapfile -t libs < <(sed -nE 's/^LIBRARY ((cic|fir)_compiler_v[0-9_]+);.*/\1/p' "${wrappers[@]}")
xelab -L "${libs[0]}" -L "${libs[1]}" -L unisims_ver -L secureip test_headroom -s headroom
xsim headroom -runall | tee result.log
grep -q '^PASS analyzer headroom' result.log
