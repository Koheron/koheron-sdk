"""Run on a freshly started signal analyzer. Temporarily enables ADC test patterns."""
import os

import numpy as np
from koheron import KoheronClient
from test import SignalAnalyzer


def main():
    client = KoheronClient(os.environ['HOST'], timeout=5)
    driver = SignalAnalyzer(client)

    def send(device, method, *args):
        client.send_command(*client.get_ids(device, method), *args)

    send('FFT', 'get_control_parameters')
    _, channel, operation, _, _, _ = client.recv('dIIddd')
    pattern = 0x330fc - (1 << 18)
    try:
        send('Ltc2387', 'set_testpat')
        for _ in range(10):
            # Each mode changes the expected word. Never discard a capture.
            for selection, add, expected in [(2, 1, 2 * pattern), (2, 0, 0), (0, 0, pattern)]:
                driver.select_adc_channel(selection)
                send('FFT', 'set_operation', add)
                samples = driver.get_data()
                bad = np.count_nonzero(samples != expected)
                if bad:
                    raise RuntimeError(f'{bad} unexpected samples, expected {expected}')
    finally:
        send('Ltc2387', 'clear_testpat')
        driver.select_adc_channel(channel)
        send('FFT', 'set_operation', operation)
        for device in ('FFT', 'Decimator'):
            send(device, 'restart_acquisition')
            client.recv('I')
    print('PASS 30 first captures, 30 million samples')


if __name__ == '__main__':
    main()
