#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)
board=${1:-alpha250}
case "$board" in
    alpha250) bits=16; period=1 ;;
    alpha15)  bits=32; period=16 ;;
    *) echo "Usage: $0 [alpha250|alpha15]" >&2; exit 2 ;;
esac
project=examples/$board/adc-dac-dma
src="$repo/examples/alpha250/adc-dac-dma"
bd="$repo/tmp/$project/fpga/adc-dac-dma.gen/sources_1/bd/system"
converter="$bd/ip/system_axis_dwidth_converter_0_0/sim/system_axis_dwidth_converter_0_0.v"
if [[ ! -f $converter ]]; then
    echo "Generate the ADC width converter first with make CFG=$project/config.mk fpga" >&2
    exit 1
fi
vivado_dir=${VIVADO_PATH:-${XILINX_ROOT:-/tools/Xilinx}/${VIVADO_VERSION:-2025.1}/Vivado}
if ! command -v xvlog >/dev/null; then
    set +u
    source "$vivado_dir/settings64.sh"
    set -u
fi
out="$repo/tmp/tests/$board-adc-dac-dma/trigger-alignment"
mkdir -p "$out"
cd "$out"
headers=("$bd"/ipshared/*/hdl/axis_infrastructure*.vh)
xvlog -i "$(dirname "${headers[0]}")" \
    "$bd"/ipshared/*/hdl/axis_{infrastructure,register_slice,dwidth_converter}*_vl_rfs.v \
    "$converter" \
    "$src/axis_packetizer_v1_0/axis_packetizer.v" "$vivado_dir/data/verilog/src/glbl.v" > compile.log 2>&1
xvlog --sv "$src/tests/trigger_alignment_tb.sv" >> compile.log 2>&1
xelab --generic_top "SAMPLE_BITS=$bits" --generic_top "SAMPLE_PERIOD=$period" \
    trigger_alignment_tb glbl -L unisims_ver -s alignment > elaborate.log 2>&1
xsim alignment --runall --onfinish quit --onerror quit > run.log 2>&1
grep 'PASS:' run.log
