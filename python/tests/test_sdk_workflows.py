"""Host workflow contracts: resolved settings, read-only diagnostics and checks."""
import ast
import contextlib
import importlib
import io
import json
import os
from pathlib import Path
import runpy
import socket
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import koheron
from koheron_sdk import check, doctor
from koheron_sdk.diagnostics import Reporter

SDK = Path(__file__).resolve().parents[2]
CFG = 'examples/red-pitaya/fft/stemlab-125-14.mk'


class MakeWorkflowTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.cache = self.root / 'cache'

    def make(self, *args, success=True):
        result = subprocess.run(['make', '--no-print-directory', *args], cwd=SDK,
            capture_output=True, text=True, timeout=15,
            env={**os.environ, 'MAKEFLAGS': '', 'MFLAGS': ''})
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        return result

    def test_info_resolves_overrides_without_creating_artifacts(self):
        result = self.make('info', f'CFG={CFG}', f'TMP={self.cache}', 'FORMAT=json',
                           'VERBOSE=1', 'MODE=production', 'N_CPUS=3', 'GCC_VERSION=15',
                           'UBOOT_VERSION=2025.1', 'MEMORY_YML=/custom/map.yml')
        values = json.loads(result.stdout)['settings']
        self.assertEqual(values['BOARD'], 'red-pitaya')
        self.assertEqual(values['UBUNTU_ARCH'], 'armhf')
        self.assertEqual(values['MODE'], 'production')
        self.assertEqual(values['N_CPUS'], '3')
        self.assertEqual(values['UBOOT_VERSION'], '2025.1')
        self.assertEqual(values['MEMORY_YML'], '/custom/map.yml')
        self.assertEqual(values['KERNEL_CC'], 'arm-linux-gnueabihf-gcc-15')
        self.assertEqual(values['INSTRUMENT_TEST'], str(SDK / 'examples/red-pitaya/fft/python/test.py'))
        self.assertTrue(values['INSTRUMENT_ZIP'].startswith(str(self.cache)))
        self.assertFalse(self.cache.exists())
        self.assertNotIn('\033', result.stdout)

    def test_info_resolves_arm64_board_and_requires_cfg(self):
        result = self.make('info', 'CFG=examples/kria-kr260/test/config.mk', 'FORMAT=json', f'TMP={self.cache}')
        values = json.loads(result.stdout)['settings']
        self.assertEqual(values['UBUNTU_ARCH'], 'arm64')
        self.assertEqual(values['GCC_ARCH'], 'aarch64-linux-gnu')
        self.assertEqual(values['VIVADO_VERSION'], '2026.2')
        self.assertEqual(values['VIVADO_VERSION'], doctor.DEFAULT_XILINX_VERSION)
        root = Path(os.getenv('XILINX_ROOT', '/tools/Xilinx'))
        self.assertEqual(values['VIVADO_PATH'], str(root / '2026.2/Vivado'))
        self.assertEqual(values['VITIS_PATH'], str(root / '2026.2/Vitis'))
        self.assertFalse(self.cache.exists())
        self.assertIn('CFG is not defined', self.make('info', success=False).stderr)

    def test_user_installation_root_supports_multiple_versions(self):
        for version in ('2025.1', '2026.1', '2026.2'):
            result = self.make('info', 'FORMAT=json', f'CFG={CFG}', f'XILINX_ROOT={self.root}',
                               f'VIVADO_VERSION={version}')
            values = json.loads(result.stdout)['settings']
            self.assertEqual(values['VIVADO_PATH'], str(self.root / version / 'Vivado'))
            self.assertEqual(values['VITIS_PATH'], str(self.root / version / 'Vitis'))

    def test_explicit_python_install_repairs_stale_stamps(self):
        requirements = self.root / '.requirements.stamp'
        requirements.touch()
        options = ('-n', f'VENV={self.root}')
        cached = self.make(*options, str(requirements))
        self.assertNotIn('pip install', cached.stdout)
        repair = self.make(*options, 'python_requirements', 'koheron_python')
        self.assertEqual(repair.stdout.count('pip install -r '), 1)
        self.assertNotIn('pip install ./python', repair.stdout)

    def test_python_requirements_repairs_broken_interpreter_offline(self):
        venv = self.root / 'venv'
        python = venv / 'bin/python3'
        python.parent.mkdir(parents=True)
        python.symlink_to(self.root / 'removed-python')
        (self.root / 'make').symlink_to(SDK / 'make')
        (self.root / 'requirements.txt').touch()
        (self.root / 'python').mkdir()
        (self.root / 'python/requirements.txt').touch()
        stamp = venv / '.requirements.stamp'
        stamp.touch()
        previous = stamp.stat().st_mtime_ns
        options = (f'SDK_PATH={self.root}', f'VENV={venv}')
        self.assertIn('pip install -r ', self.make('-n', 'koheron_python', *options).stdout)
        with patch.dict(os.environ, PIP_NO_INDEX='1', PIP_DISABLE_PIP_VERSION_CHECK='1'):
            self.make('python_requirements', *options)
        self.assertGreater(stamp.stat().st_mtime_ns, previous)
        prefix = subprocess.check_output([python, '-c', 'import pip, sys; print(sys.prefix)'], text=True)
        self.assertEqual(Path(prefix.strip()), venv)

    def test_examples_use_pinned_external_client(self):
        pin = (SDK / 'python/requirements.txt').read_text().splitlines()
        self.assertIn(f'koheron=={koheron.__version__}', pin)
        self.assertFalse(Path(koheron.__file__).resolve().is_relative_to(SDK / 'python'))
        # Import each example's client symbols without executing hardware scripts.
        for script in (SDK / 'examples').rglob('*.py'):
            for node in ast.walk(ast.parse(script.read_bytes(), filename=str(script))):
                if isinstance(node, ast.ImportFrom) and (node.module or '').split('.')[0] == 'koheron':
                    with self.subTest(script=script, module=node.module):
                        module = importlib.import_module(node.module)
                        for name in node.names:
                            self.assertTrue(hasattr(module, name.name), name.name)

    def test_hardware_scripts_select_configured_instrument_and_host(self):
        for cfg in ('alpha15/vco/config.mk', 'red-pitaya/adc-dac/stemlab-125-14.mk'):
            with self.subTest(cfg=cfg):
                result = self.make('info', f'CFG=examples/{cfg}', 'FORMAT=json')
                settings = json.loads(result.stdout)['settings']
                with patch.dict(os.environ, HOST='board.invalid'), \
                        patch('koheron.connect', side_effect=ConnectionRefusedError) as connect:
                    with self.assertRaises(ConnectionRefusedError):
                        runpy.run_path(settings['INSTRUMENT_TEST'], run_name='__main__')
                    args, kwargs = connect.call_args
                    self.assertEqual(args[0], 'board.invalid')
                    self.assertEqual(args[1] if len(args) > 1 else kwargs['name'], settings['NAME'])

    def test_cluster_validates_all_hosts_before_connecting(self):
        script = SDK / 'examples/red-pitaya/cluster/test.py'
        with patch('koheron.connect') as connect, patch('socket.gethostbyname') as resolve:
            for hosts in ('', 'one', 'one,two,,four', 'one,two,three,one', 'one,two,three,ONE',
                          'one,two,three,four,five'):
                with patch.dict(os.environ, HOST=hosts), self.assertRaises(SystemExit):
                    runpy.run_path(str(script), run_name='__main__')
            resolve.assert_not_called()
            addresses = ['192.0.2.4', '192.0.2.3', '192.0.2.2', '192.0.2.1']
            for last in (addresses[0], socket.gaierror('unknown host')):
                resolve.side_effect = addresses[:3] + [last]
                with patch.dict(os.environ, HOST='one,two,three,four'), self.assertRaises(SystemExit):
                    runpy.run_path(str(script), run_name='__main__')
            connect.assert_not_called()
            resolve.side_effect = addresses
            connect.side_effect = [None, None, None, ConnectionRefusedError]
            with patch.dict(os.environ, HOST='one, two,three,four'), self.assertRaises(ConnectionRefusedError):
                runpy.run_path(str(script), run_name='__main__')
            self.assertEqual([call.args[0] for call in connect.call_args_list], addresses)

    def test_doctor_uses_resolved_memory_selection(self):
        memory = self.root / 'selected.yml'
        memory.write_text('memory: []\n')
        result = self.make('doctor', 'TARGET=check', f'CFG={CFG}', 'FORMAT=json',
                           f'TMP={self.cache}', f'MEMORY_YML={memory}', f'HOST_PYTHON={sys.executable}',
                           'VIVADO_PATH=/absent', 'VITIS_PATH=/absent')
        report = json.loads(result.stdout)
        self.assertTrue(report['ok'])
        self.assertEqual(report['settings']['MEMORY_YML'], str(memory))
        self.assertFalse(self.cache.exists())

    def test_missing_selected_memory_is_an_actionable_json_failure(self):
        result = self.make('doctor', 'TARGET=check', f'CFG={CFG}', 'FORMAT=json',
                           f'MEMORY_YML={self.root}/missing.yml', f'HOST_PYTHON={sys.executable}', success=False)
        report = json.loads(result.stdout)
        self.assertFalse(report['ok'])
        self.assertTrue(any('Selected memory.yml missing' in entry['message'] for entry in report['checks']))


class DoctorTest(unittest.TestCase):
    def run_doctor(self, target):
        stream = io.StringIO()
        with contextlib.redirect_stdout(stream), patch.dict(os.environ, {'CFG': ''}):
            result = doctor.main(['--sdk-path', str(SDK), '--target', target, '--format', 'json'])
        return result, json.loads(stream.getvalue())

    def test_web_and_server_skip_xilinx_checks(self):
        with patch.object(doctor, 'check_xilinx') as xilinx, patch.object(doctor, 'check_docker') as docker:
            for target in ('web', 'server'):
                code, value = self.run_doctor(target)
                self.assertEqual(code, 0)
                self.assertTrue(value['ok'])
                self.assertEqual(value['target'], target)
            xilinx.assert_not_called()
            self.assertEqual(docker.call_count, 2)

    def test_image_requires_boot_tools(self):
        with patch.object(doctor, 'check_xilinx') as xilinx, patch.object(doctor, 'check_docker'):
            self.run_doctor('image')
            self.assertTrue(xilinx.call_args.kwargs['boot'])

    def test_missing_packaging_and_flash_tools(self):
        with patch.object(doctor, 'check_xilinx'), patch.object(doctor, 'check_docker'), \
                patch.object(doctor, 'check_python'), patch.object(doctor, 'command_output', return_value=(0, '')):
            for target, missing in (('image', 'zip'), ('flash', 'udisksctl'), ('flash', 'eject')):
                with self.subTest(target=target, missing=missing), \
                        patch.object(doctor.shutil, 'which', side_effect=lambda tool: None if tool == missing else tool):
                    code, report = self.run_doctor(target)
                    self.assertNotEqual(code, 0)
                    self.assertTrue(any(missing in item['message'] for item in report['checks']))

    def test_standalone_doctor_resolves_arm64_configuration(self):
        stream = io.StringIO()
        with contextlib.redirect_stdout(stream), patch.object(doctor, 'check_docker') as docker:
            code = doctor.main(['--sdk-path', str(SDK), '--target', 'server',
                                '--cfg', 'examples/kria-kr260/test/config.mk', '--format', 'json'])
        self.assertEqual(code, 0)
        self.assertEqual(docker.call_args.kwargs['image'], 'cross-armhf:26.04')
        self.assertEqual(json.loads(stream.getvalue())['settings']['BOARD'], 'kria-kr260')

    def test_unreachable_docker_is_a_failure_with_recovery_command(self):
        reporter = Reporter(format='json')
        with patch.object(doctor.shutil, 'which', return_value='/usr/bin/docker'), \
             patch.object(doctor, 'command_output', return_value=(1, 'permission denied')):
            doctor.check_docker(reporter)
        self.assertEqual(reporter.errors, 1)
        self.assertIn('docker info', reporter.checks[-1]['remedy'])


class LocalCheckTest(unittest.TestCase):
    def test_malformed_settings_return_json_errors_without_running_checks(self):
        for data in ([], {}, {'settings': []}, {'settings': {'CONFIG_MK': '/config.mk'}},
                     {'settings': {'CONFIG_MK': '/config.mk', 'MEMORY_YML': 1}}):
            for command in (check.main, doctor.main):
                with self.subTest(data=data, command=command.__module__):
                    stream = io.StringIO()
                    with contextlib.redirect_stdout(stream), patch.object(sys, 'stdin', io.StringIO(json.dumps(data))), \
                         patch.object(check, 'run_check') as run:
                        code = command(['--sdk-path', str(SDK), '--format', 'json', '--settings-stdin'])
                    self.assertEqual(code, 1)
                    value = json.loads(stream.getvalue())
                    self.assertFalse(value['ok'])
                    self.assertIn('CONFIG_MK and MEMORY_YML', value['checks'][-1]['message'])
                    run.assert_not_called()

    def test_config_override_and_host_suites_do_not_call_hardware_tests(self):
        stream = io.StringIO()
        settings = {'CONFIG_MK': str(SDK / CFG), 'MEMORY_YML': '/selected/map.yml'}
        with contextlib.redirect_stdout(stream), patch.object(sys, 'stdin', io.StringIO(json.dumps({'settings': settings}))), \
             patch.object(check, 'run_check') as run:
            self.assertEqual(check.main(['--sdk-path', str(SDK), '--format', 'json', '--settings-stdin']), 0)
        value = json.loads(stream.getvalue())
        self.assertFalse(value['hardware_tests'])
        commands = [call.args[2] for call in run.call_args_list]
        self.assertIn('/selected/map.yml', commands[0])
        self.assertEqual(len(commands), 1 + len(check.SUITES))
        self.assertTrue(all('-m' in command and 'unittest' in command for command in commands[1:]))

    def test_failed_host_check_preserves_diagnostic_output(self):
        reporter = Reporter(format='json')
        with patch.dict(os.environ, {'CFG': CFG, 'HOST': 'example.invalid', 'TIMEOUT': '0.01',
                                     'ENFORCE_TIMING': '1', 'BOARD_PATH': '/selected/board',
                                     'VIVADO_VERSION': '2026.1', 'HOST_PYTHON': '.venv/bin/python3'}):
            check.run_check(reporter, 'failing fixture', [sys.executable, '-c',
                'import os, sys; assert not any(key in os.environ for key in ("CFG", "BOARD_PATH", "VIVADO_VERSION", "HOST", "TIMEOUT", "HOST_PYTHON", "ENFORCE_TIMING")); '
                'print("specific failure", file=sys.stderr); sys.exit(9)'], SDK)
        self.assertEqual(reporter.errors, 1)
        self.assertEqual(reporter.checks[0]['output'], 'specific failure')

    def test_missing_dependencies_fail_without_installing_them(self):
        stream = io.StringIO()
        with contextlib.redirect_stdout(stream), patch.object(check.importlib.util, 'find_spec', return_value=None), \
             patch.object(check, 'run_check') as run:
            self.assertEqual(check.main(['--sdk-path', str(SDK), '--format', 'json']), 1)
        value = json.loads(stream.getvalue())
        self.assertFalse(value['ok'])
        self.assertTrue(all('make python_requirements' in item['remedy'] for item in value['checks']))
        run.assert_not_called()

    def test_host_report_includes_unittest_count(self):
        reporter = Reporter(format='json')
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            (root / 'test_count.py').write_text('import unittest\nclass CountTest(unittest.TestCase):\n'
                                               '    def test_value(self): self.assertEqual(1 + 1, 2)\n')
            check.run_check(reporter, 'fixture suite', [sys.executable, '-m', 'unittest',
                            'discover', '-s', str(root)], SDK)
        self.assertEqual(reporter.errors, 0)
        self.assertEqual(reporter.checks[0]['tests'], 1)


if __name__ == '__main__':
    unittest.main()
