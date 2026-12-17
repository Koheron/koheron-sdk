"""Exercise the FFT loopback helpers without a board."""
from pathlib import Path
import sys
from contextlib import ExitStack
import unittest
from unittest.mock import Mock, call, patch

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'python'))
import sweeps


class SweepTest(unittest.TestCase):
    def setUp(self):
        self.fft = Mock(n_pts=8192)
        self.fft.get_number_averages.return_value = 1023
        self.fft.get_control_parameters.return_value = (0, 0, 200e6, 1, .25, .375, 3, 2)
        self.fft.get_fs.return_value = 200e6
        self.generator = Mock()
        self.generator.settings.side_effect = lambda ch: dict(channel=ch, output_enabled=False)
        self.sweep = sweeps.Sweep(self.fft, self.generator, 200e6)
        stack = ExitStack()
        self.addCleanup(stack.close)
        for name, result in [('FFT', self.fft), ('PhaseModulator', self.generator),
                             ('connect', Mock())]:
            stack.enter_context(patch.object(sweeps, name, return_value=result))
        stack.enter_context(patch.object(sweeps.time, 'sleep'))

    def test_only_measurable_harmonics_at_both_clocks(self):
        for fs in [200e6, 250e6]:
            sweep = sweeps.Sweep(self.fft, self.generator, fs)
            np.testing.assert_array_equal(sweep.bins([0, 1e6, fs / 2, 120e6]),
                                          [41] if fs == 200e6 else [33, 3932])
            bins = sweep.bins(np.array([5, 10.7, 21.4, 30, 40]) * 1e6, harmonic=3)
            self.assertEqual(len(bins), 4 if fs == 200e6 else 5)
            self.assertTrue(np.all(3 * bins < 4096))

    def test_reverse_direction_keeps_tone_on_for_leakage_read(self):
        signal = np.zeros(4096)
        signal[100] = 1
        sequence = Mock()
        sequence.attach_mock(self.fft.read_psd, 'read')
        sequence.attach_mock(self.generator.tone, 'tone')
        sequence.attach_mock(self.generator.mute, 'mute')
        self.fft.read_psd.side_effect = [signal, signal * 1e-8]
        np.testing.assert_allclose(self.sweep.crosstalk(1, 1, [100]), [-80])
        self.assertEqual(sequence.mock_calls, [
            call.tone(100 * 200e6 / 8192, channel=1), call.read(), call.read(), call.mute(1)])
        self.assertEqual([c.args[0] for c in self.fft.set_input_channel.call_args_list], [1, 0])

    def test_wrong_peak_and_clock_change_abort_and_mute(self):
        self.fft.read_psd.return_value = np.ones(4096)
        for fs, reason in [(200e6, 'loopback'), (250e6, 'Sample rate')]:
            self.fft.get_fs.return_value = fs
            with self.assertRaisesRegex(RuntimeError, reason):
                self.sweep.distortion([32])
            self.generator.mute.assert_called_with(0)

    def test_interrupt_restores_channel_window_and_muted_settings(self):
        self.fft.read_psd.side_effect = KeyboardInterrupt
        with self.assertRaises(KeyboardInterrupt):
            with sweeps.measurement() as sweep:
                sweep.distortion([100])
        self.generator.mute.assert_called_once_with(0)
        self.assertEqual([c.kwargs for c in self.generator.configure.call_args_list],
                         [dict(channel=i, output_enabled=False) for i in range(2)])
        self.fft.set_input_channel.assert_called_with(1)
        self.fft.set_fft_window.assert_called_with(3)

    def test_checks_restore_before_returning(self):
        original = self.fft.get_control_parameters.return_value
        self.fft.get_control_parameters.side_effect = [original, (*original[:6], 0, 2)]
        with self.assertRaisesRegex(RuntimeError, 'not restored'):
            with sweeps.measurement():
                pass

    def test_does_not_take_over_running_generator(self):
        self.generator.settings.side_effect = lambda ch: dict(output_enabled=ch == 1)
        with self.assertRaisesRegex(RuntimeError, 'Mute both'):
            with sweeps.measurement():
                self.fail('unexpected measurement')
        self.fft.set_fft_window.assert_not_called()
        self.generator.configure.assert_not_called()


if __name__ == '__main__':
    unittest.main()
