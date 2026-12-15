#!/usr/bin/env bash
# Launch the AMD web installer interactively. The user selects tools and licenses.
set -euo pipefail

installer=${1:-"$HOME/Downloads/FPGAs_AdaptiveSoCs_Unified_SDI_2026.2_1109_1430_Lin64.bin"}
if [[ ! -f "$installer" || ! -r "$installer" ]]; then
    printf 'Installer not found at %s\n' "$installer" >&2
    printf '%s\n' 'Download the Linux Self Extracting Web Installer from AMD' \
        'https://www.amd.com/en/support/downloads/adaptive-socs-and-fpgas/development-tools/2026-2.html' \
        'Verify the download and run bash fpga/install_vivado.sh /path/to/installer.bin' >&2
    exit 1
fi

printf '%s\n' 'Choose Vitis (includes Vivado), Zynq-7000 and, for KR260, Kria K26.' \
    "Use ${XILINX_ROOT:-/tools/Xilinx} as the installation root, or set XILINX_ROOT to your chosen directory."
exec bash -- "$installer" --nox11
