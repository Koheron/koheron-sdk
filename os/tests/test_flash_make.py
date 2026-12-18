"""Exercise flash selection and archive handling without touching devices."""
import hashlib
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile


SDK = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('flash_all', SDK / 'os/scripts/flash_all.py')
flash = importlib.util.module_from_spec(spec)
spec.loader.exec_module(flash)


class FlashSelectionTest(unittest.TestCase):
    def test_explicit_selection_never_falls_back_to_auto(self):
        for env in ({'FLASH_DEVICE': ''}, {'FLASH_DEVICES': ' '},
                    {'FLASH_DEVICE': 'sdb', 'FLASH_DEVICES': 'sdc'}):
            with self.subTest(env=env), patch.dict(os.environ, env, clear=True), \
                    patch.object(flash, 'candidate_disks') as auto, self.assertRaises(SystemExit):
                flash.select_disks()
            auto.assert_not_called()

    def test_device_lists_preserve_empty_comma_fields(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(flash, 'manual_disks') as manual:
            for value in (',sdb', 'sdb,', 'sdb,,sdc', 'sdb,  ,sdc'):
                os.environ['FLASH_DEVICES'] = value
                with self.subTest(value=value), self.assertRaisesRegex(SystemExit, 'empty device'):
                    flash.select_disks()
            manual.assert_not_called()
            os.environ['FLASH_DEVICES'] = ' sdb, sdc  sdd '
            flash.select_disks()
            manual.assert_called_once_with(['sdb', 'sdc', 'sdd'])

    def test_protects_all_root_backing_devices(self):
        with patch.object(flash, 'sh', side_effect=['/dev/mapper/root[/@]', 'dm-0\nmmcblk0p2\nmmcblk0\n']), \
                patch.object(os.path, 'exists', return_value=True), \
                self.assertRaisesRegex(SystemExit, 'root disk'):
            flash.manual_disks(['/dev/mmcblk0'])

    def test_invalid_paths_and_duplicate_devices_are_rejected(self):
        with patch.object(flash, 'root_devices', return_value={'/dev/sda'}), \
                patch.object(os.path, 'exists', return_value=True), patch.object(os.path, 'isdir', return_value=True), \
                patch.object(flash, 'get_props', return_value=({}, 10**10, True)), \
                patch.object(flash, 'device_size_str', return_value='10G'):
            with self.assertRaises(SystemExit):
                flash.manual_disks(['/typo/sdb'])
            with self.assertRaisesRegex(SystemExit, 'Duplicate'):
                flash.manual_disks(['sdb', '/dev/sdb'])

    def test_image_readers_keep_the_verified_archive_open(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'release.zip'
            replacement = path.with_suffix('.new')
            for target, data in ((path, b'original'), (replacement, b'new')):
                with zipfile.ZipFile(target, 'w') as archive:
                    archive.writestr('board.img', data)
                    archive.writestr('board.img.sha256', hashlib.sha256(data).hexdigest())
            with zipfile.ZipFile(path) as archive:
                reader, _, _, expected = flash.image_source(archive)
                replacement.replace(path)
                with reader() as stream:
                    self.assertEqual(hashlib.sha256(stream.read()).hexdigest(), expected)


class FlashMakeTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        os_path = self.root / 'os'
        (os_path / 'scripts').mkdir(parents=True)
        shutil.copyfile(SDK / 'os/compiler-settings.mk', os_path / 'compiler-settings.mk')
        (os_path / 'scripts/flash_all.py').write_text('''import os, pathlib, sys
root = pathlib.Path(sys.argv[1]).parent
(root / 'targets').write_text(repr((os.getenv('FLASH_DEVICE'), os.getenv('FLASH_DEVICES'))))
with (root / 'events').open('a') as stream:
    stream.write('flash ' + pathlib.Path(sys.argv[1]).read_text() + '\\n')
''')
        for name in ('build_image.sh', 'finalize_rootfs.sh', 'chroot_overlay.sh'):
            (os_path / 'scripts' / name).touch()
        (os_path / 'extlinux.conf').touch()
        for name in ('requirements.stamp', 'base.tgz', 'overlay.tar'):
            (self.root / name).touch()
        venv = self.root / 'venv'
        (venv / 'bin').mkdir(parents=True)
        (venv / 'bin/python3').symlink_to(sys.executable)
        self.release = self.root / 'test-review.zip'
        self.harness = self.root / 'Makefile'
        self.harness.write_text(f'''SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
OS_PATH := {os_path}
WEB_PATH := {SDK}/web
SERVER_PATH := {SDK}/server
TMP := {self.root}
TMP_PROJECT_PATH := {self.root}
TMP_OS_PATH := {self.root}/os-output
BOARD := test
NAME := review
CFG := example/config.mk
VENV := {venv}
PYTHON_REQUIREMENTS_STAMP := {self.root}/requirements.stamp
.PHONY: FORCE
FORCE:
include {SDK}/os/rootfs.mk
$(RELEASE_ZIP):
\t@sleep 0.05
\t@echo assemble >> {self.root}/events
\t@printf 'updated' > $@
''')

    def make(self, *goals):
        return subprocess.run(['make', '--no-print-directory', '-j4', '-f', str(self.harness),
            f'BASE_ROOTFS_TAR={self.root}/base.tgz', f'OVERLAY_TAR={self.root}/overlay.tar',
            '-o', str(self.root / 'base.tgz'), '-o', str(self.root / 'overlay.tar'),
            '-o', str(self.root / 'manifest-test-review.txt'), *goals],
            cwd=self.root, text=True, capture_output=True, timeout=10,
            env={key: value for key, value in os.environ.items()
                 if key not in ('MAKEFLAGS', 'MFLAGS', 'FLASH_DEVICE', 'FLASH_DEVICES')})

    def test_make_distinguishes_automatic_and_explicit_targets(self):
        self.release.write_text('existing')
        for options, targets in (([], (None, None)), (['FLASH_DEVICE='], ('', None)),
                                 (['FLASH_DEVICE=/dev/sdb'], ('/dev/sdb', None)),
                                 (['FLASH_DEVICES=sdb,sdc'], (None, 'sdb,sdc'))):
            with self.subTest(options=options):
                result = self.make('flash', *options)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual((self.root / 'targets').read_text(), repr(targets))

    def test_flash_preserves_existing_image_even_when_build_time_changes(self):
        self.release.write_text('existing')
        stamp = self.release.stat().st_mtime_ns
        result = self.make('BUILD_TIME_UTC=20990101.000000', 'flash')
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.release.stat().st_mtime_ns, stamp)
        self.assertEqual((self.root / 'events').read_text(), 'flash existing\n')

    def test_missing_image_fails_before_flashing(self):
        result = self.make('flash')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Run make CFG=example/config.mk image first', result.stderr)
        self.assertFalse((self.root / 'events').exists())

    def test_explicit_image_and_flash_goals_wait_for_assembly(self):
        self.release.write_text('existing')
        source = self.root / 'os/scripts/build_image.sh'
        source.write_text('# changed image input\n')
        # Back-to-back writes can share a filesystem timestamp.
        newer = self.release.stat().st_mtime_ns + 1
        os.utime(source, ns=(newer, newer))
        result = self.make('image', 'flash')
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((self.root / 'events').read_text(), 'assemble\nflash updated\n')

    def test_explicit_unchanged_image_and_flash_reuse_existing_archive(self):
        self.release.write_text('existing')
        result = self.make('image', 'flash')
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((self.root / 'events').read_text(), 'flash existing\n')


if __name__ == '__main__':
    unittest.main()
