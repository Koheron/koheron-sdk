#!/usr/bin/env python3

import os
from pprint import pprint
from koheron import command, connect
import numpy as np

class SignalAnalyzer:
    def __init__(self, client):
        self.client = client

    def _to_two_complement(self, data):
        nbits = 19  # Signed sum or difference of two 18-bit ADCs
        nmax = 2**nbits
        return (np.int32(data % nmax) - nmax/2) % nmax - nmax/2

    @command(classname='Dma')
    def get_data(self):
        data = self.client.recv_array(1000000, dtype='int32')
        if data[0] == np.iinfo(np.int32).min:
            raise RuntimeError("Signal analyzer DMA capture failed")
        return self._to_two_complement(data)

    @command(classname='FFT')
    def select_adc_channel(self, channel):
        pass

    @command(classname='Ltc2387')
    def range_select(self, channel, range):
        pass

if __name__=="__main__":
    host = os.getenv('HOST', '192.168.1.100')
    client = connect(host, name='signal-analyzer')
    pprint(client.commands)
    driver = SignalAnalyzer(client)

    for channel in [0,1]:
        for range in [0,1]:

            data = driver.select_adc_channel(channel)
            data = driver.range_select(channel,range)
            data = driver.get_data()

            print(f"CHANNEL = {channel} / RANGE = {[2,8][range]} V")
            print(f"Mean      = {np.mean(data)}")
            print(f"Std. dev. = {np.std(data)}")
            print(f"Min       = {np.min(data)}")
            print(f"Max       = {np.max(data)}")
            print()

