"""Check runtime release selection independently of the installed FPGA tools."""
from pathlib import Path
import subprocess
import unittest


SDK = Path(__file__).resolve().parents[2]


class OsVersionsTest(unittest.TestCase):
    def versions(self, board, vivado, *overrides):
        harness = '''include Makefile
.PHONY: print-os-versions
print-os-versions:
\t@printf '%s\\n' '$(LINUX_TAG)' '$(LINUX_URL)' '$(UBUNTU_VERSION)' '$(UBOOT_TAG)' '$(DTREE_TAG)' '$(ATRUST_TAG)' '$(VIVADO_PATH)' '$(UBUNTU_ARCH)' '$(UBOOT_URL)' '$(DTREE_VERSION)' '$(ARMTRUST_URL)'
'''
        result = subprocess.run(
            ['make', '--no-print-directory', '-f', '-', 'print-os-versions',
             f'CFG=examples/{board}/config.mk', 'XILINX_ROOT=/tools/Xilinx', f'VIVADO_VERSION={vivado}', *overrides],
            input=harness, cwd=SDK, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return result.stdout.splitlines()

    def test_latest_runtime_is_independent_of_supported_toolchain(self):
        for board, arch in (('alpha250/fft', 'armhf'), ('kria-kr260/test', 'arm64')):
            for vivado in ('2025.1', '2025.2', '2026.1'):
                with self.subTest(board=board, vivado=vivado):
                    values = self.versions(board, vivado)
                    self.assertEqual(values[:3], [
                        'xilinx-linux-85261a88dc955839e3dabe5339b3a8d86ec545db',
                        'https://github.com/Xilinx/linux-xlnx/archive/85261a88dc955839e3dabe5339b3a8d86ec545db.tar.gz',
                        '26.04.1'])
                    self.assertEqual(values[3:5], ['xilinx-uboot-v2026.2', f'xilinx_v{vivado}'])
                    self.assertEqual(values[5], f'arm-trust-v{vivado}' if arch == 'arm64' else '')
                    self.assertEqual(values[6:8], [f'/tools/Xilinx/{vivado}/Vivado', arch])
                    self.assertEqual(values[8], 'https://github.com/Xilinx/u-boot-xlnx/archive/refs/tags/xilinx_v2026.2.tar.gz')
                    checksums = (SDK / 'os/source-checksums.sha256').read_text()
                    self.assertIn(f'linux-xlnx-{values[0]}.tar.gz', checksums)
                    for archive in (f'u-boot-xlnx-xilinx-uboot-v{vivado}.tar.gz',
                                    f'device-tree-xlnx-xilinx_v{vivado}.tar.gz',
                                    f'arm-trust-xlnx-arm-trust-v{vivado}.tar.gz'):
                        self.assertIn(archive, checksums)

    def test_2026_2_uses_the_last_hsi_generator_and_new_firmware_tag(self):
        for board in ('alpha250/fft', 'kria-kr260/test'):
            values = self.versions(board, '2026.2')
            self.assertEqual(values[0], 'xilinx-linux-85261a88dc955839e3dabe5339b3a8d86ec545db')
            self.assertEqual(values[4], 'xilinx_v2026.1')
            self.assertEqual(values[6], '/tools/Xilinx/2026.2/Vivado')
            self.assertEqual(values[9], '2026.1')
            if values[7] == 'arm64':
                self.assertEqual(values[5], 'arm-trust-v2026.2')
                self.assertTrue(values[10].endswith('/refs/tags/xilinx_v2026.2.tar.gz'))
                self.assertIn(f'arm-trust-xlnx-{values[5]}.tar.gz', (SDK / 'os/source-checksums.sha256').read_text())

    def test_uboot_release_tags_and_checksums(self):
        checksums = (SDK / 'os/source-checksums.sha256').read_text()
        for version, ref in (('2026.1', 'xilinx-v2026.1'), ('2026.2', 'xilinx_v2026.2')):
            with self.subTest(version=version):
                values = self.versions('alpha250/fft', '2026.2', f'UBOOT_VERSION={version}')
                self.assertEqual(values[3], f'xilinx-uboot-v{version}')
                self.assertTrue(values[8].endswith(f'/refs/tags/{ref}.tar.gz'))
                self.assertIn(f'u-boot-xlnx-{values[3]}.tar.gz', checksums)

    def test_numeric_linux_overrides_select_the_original_tags(self):
        for version in ('2025.1', '2026.1'):
            numeric = self.versions('alpha250/fft', '2026.1', f'LINUX_VERSION={version}')
            tagged = self.versions('alpha250/fft', '2026.1', f'LINUX_VERSION=xilinx-v{version}')
            self.assertEqual(numeric, tagged)
            self.assertIn(f'linux-xlnx-{numeric[0]}.tar.gz', (SDK / 'os/source-checksums.sha256').read_text())

    def test_older_runtime_can_be_selected_with_newer_tools(self):
        values = self.versions('alpha250/fft', '2026.1',
                               'LINUX_VERSION=xilinx-v2025.1', 'UBUNTU_VERSION=24.04.5', 'UBOOT_VERSION=2025.1')
        self.assertEqual(values[0], 'xilinx-linux-v2025.1')
        self.assertIn('xilinx-v2025.1.tar.gz', values[1])
        self.assertEqual(values[2:5], ['24.04.5', 'xilinx-uboot-v2025.1', 'xilinx_v2026.1'])
        self.assertEqual(values[8], 'https://github.com/Xilinx/u-boot-xlnx/archive/refs/tags/xilinx-v2025.1.tar.gz')


if __name__ == '__main__':
    unittest.main()
