"""Compile the runtime overlay with the real make recipes and resolve fixups."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SDK = Path(__file__).resolve().parents[2]


@unittest.skipUnless(all(shutil.which(t) for t in ('dtc', 'fdtget', 'fdtoverlay')),
                     'requires device-tree-compiler')
class RuntimeOverlayMakeTest(unittest.TestCase):
    def test_dma_ownership(self):
        # Model the HSI labels used by the overrides, including the S2MM
        # channel that would otherwise stay attached to the UIO device.
        source = """\
/dts-v1/;
/ {
    axi_dma_0: dma {
        compatible = "xlnx,axi-dma-1.00.a";
        interrupts = <0 30 4>;
        dma-channel@80000030 {};
    };
    amba: bus {};
    intc: interrupt-controller {};
    decimator0_adc_axis_fifo: fifo0 {};
    decimator1_adc_axis_fifo: fifo1 {};
    decimator2_adc_axis_fifo: fifo2 {};
};
"""
        mmio = [
            'alpha15/adc-dac-dma', 'alpha15/adc-stream-to-disk', 'alpha15/signal-analyzer',
            'alpha250/adc-dac-dma', 'alpha250/adc-dma-chirp', 'alpha250/dpll',
            'alpha250/tests-network', 'alpha250/vector-network-analyzer',
            'red-pitaya/tests/dma', 'red-pitaya/tests/dma-sg', 'red-pitaya/vector-network-analyzer',
        ]
        uio = {
            'alpha250/phase-noise-analyzer': 'irq-timer',
            'alpha250-4/phase-noise-analyzer': 'uio-dma-s2mm',
            'red-pitaya/phase-noise-analyzer': 'irq-timer',
        }
        for project in [*mmio, *uio]:
            with self.subTest(project=project), tempfile.TemporaryDirectory() as directory:
                config = 'stemlab-125-14.mk' if project.startswith('red-pitaya/') else 'config.mk'
                override = subprocess.check_output([
                    'make', '-s', '--no-print-directory', f'CFG=examples/{project}/{config}',
                    '--eval=print-override: ; @echo $(OVERRIDE_DTSI)', 'print-override',
                ], cwd=SDK, text=True).strip()
                tree = Path(directory) / 'test.dtb'
                subprocess.run(['dtc', '-q', '-I', 'dts', '-O', 'dtb', '-o', tree],
                               input=source + f'/include/ "{SDK / override}"\n', text=True, check=True)

                def dma_property(name):
                    return subprocess.check_output(['fdtget', tree, '/dma', name], text=True).strip()

                if project in uio:
                    self.assertEqual(dma_property('status'), 'okay')
                    self.assertEqual(dma_property('compatible'), 'generic-uio')
                    self.assertEqual(dma_property('linux,uio-name'), uio[project])
                    self.assertEqual(dma_property('interrupts'), '0 30 4')
                    children = subprocess.check_output(['fdtget', '-l', tree, '/dma'], text=True)
                    self.assertNotIn('dma-channel@', children)
                else:
                    self.assertEqual(dma_property('status'), 'disabled')

    def test_board_overlay_uses_dtc_without_building_kernel(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / 'board.dtso'
            source.write_text('/dts-v1/; /plugin/; &{/} { model = "Probe board"; };\n')
            preprocessor = root / 'preprocessor.py'
            preprocessor.write_text('''import pathlib, shutil, sys
args = sys.argv[1:]
shutil.copyfile(args[-1], args[args.index('-o') + 1])
''')
            target = root / 'os/board-overlay/board.dtbo'
            kernel = root / 'linux/.built_all'
            harness = f'''\
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:
NAME := test
OS_PATH := {SDK}/os
FPGA_PATH := {SDK}/fpga
SDK_PATH := {SDK}
TMP_OS_PATH := {root}/os
TMP := {root}
LINUX_PATH := {root}/linux
LINUX_BUILD_STAMP := {kernel}
BOARD_DTSO := {source}
DTC_BIN := {shutil.which('dtc')}
%/:
\tmkdir -p $@
.PHONY: FORCE
FORCE:
include {SDK}/os/os.mk
OS_HOSTCC := {sys.executable} {preprocessor}
{kernel}:
\t@echo 'Board overlay must not trigger a full kernel build' >&2; exit 1
'''
            for attempt in range(2):
                result = subprocess.run(['make', '--no-print-directory', '-f', '-', str(target)],
                                        input=harness, text=True, capture_output=True, timeout=10)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertFalse(kernel.exists())
                if attempt == 0: timestamp = target.stat().st_mtime_ns
                else: self.assertEqual(target.stat().st_mtime_ns, timestamp)
            model = subprocess.check_output(['fdtget', str(target),
                                             '/fragment@0/__overlay__', 'model'], text=True)
            self.assertEqual(model.strip(), 'Probe board')

    def test_device_overlay_avoids_permanent_properties_and_keeps_fixups(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            overlay = root / 'os/pl-overlay'
            overlay.mkdir(parents=True)
            hard = root / 'os/hard/test.xsa'
            hard.parent.mkdir(); hard.touch(); os.utime(hard, (1, 1))
            source = root / 'fpga/test.xsa'
            source.parent.mkdir(); source.touch(); os.utime(source, (1, 1))
            unpacked = root / 'os/device-tree-xlnx-xilinx_v2025.1/.unpacked'
            unpacked.parent.mkdir(); unpacked.touch(); os.utime(unpacked, (1, 1))
            archive = root / 'device-tree-xlnx-xilinx_v2025.1.tar.gz'
            archive.touch(); os.utime(archive, (1, 1))
            memory = root / 'memory.yml'; memory.touch()
            (overlay / 'memory.dtsi').write_text('')
            (overlay / 'pl.dtsi').write_text('''\
&fpga_full {
    firmware-name = ".bin";
    sample_clk: sample-clock {
        compatible = "fixed-clock";
        #clock-cells = <0>;
        clock-frequency = <250000000>;
    };
    peripheral: test-device { clocks = <&sample_clk>; };
};
''')
            harness = f'''\
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:
NAME := test
OS_PATH := {SDK}/os
FPGA_PATH := {SDK}/fpga
TMP_OS_PATH := {root}/os
TMP := {root}
TMP_FPGA_PATH := {root}/fpga
MEMORY_YML := {memory}
VIVADO_VERSION := 2025.1
DTC_BIN := {shutil.which('dtc')}
%/:
\tmkdir -p $@
.PHONY: FORCE
FORCE:
include {SDK}/os/os.mk
'''
            target = root / 'os/pl.dtbo'
            result = subprocess.run(['make', '--no-print-directory', '-f', '-', str(target)],
                                    input=harness, text=True, capture_output=True, timeout=10)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            nodes = subprocess.check_output(['fdtget', '-l', str(target), '/'], text=True)
            self.assertNotIn('__symbols__', nodes)
            self.assertIn('__fixups__', nodes)
            self.assertIn('__local_fixups__', nodes)
            properties = subprocess.check_output(
                ['fdtget', '-p', str(target), '/fragment@0/__overlay__'], text=True)
            self.assertNotIn('firmware-name', properties)
            base = root / 'base.dts'
            base.write_text('/dts-v1/; / { fpga_full: fpga-region { compatible = "fpga-region"; }; };')
            subprocess.run(['dtc', '-@', '-I', 'dts', '-O', 'dtb', '-o', str(root / 'base.dtb'), str(base)], check=True)
            merged = root / 'merged.dtb'
            subprocess.run(['fdtoverlay', '-i', str(root / 'base.dtb'), '-o', str(merged), str(target)], check=True)
            clock = subprocess.check_output(['fdtget', '-t', 'x', str(merged), '/fpga-region/sample-clock', 'phandle'], text=True)
            reference = subprocess.check_output(['fdtget', '-t', 'x', str(merged), '/fpga-region/test-device', 'clocks'], text=True)
            self.assertEqual(reference, clock)
            # Re-running must not rewrite an unchanged normalized source.
            stamp = (overlay / 'pl-koheron.dtsi').stat().st_mtime_ns
            result = subprocess.run(['make', '--no-print-directory', '-f', '-', str(target)],
                                    input=harness, text=True, capture_output=True, timeout=10)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual((overlay / 'pl-koheron.dtsi').stat().st_mtime_ns, stamp)


if __name__ == '__main__':
    unittest.main()
