#!/usr/bin/env python
# -*- coding: utf-8 -*-

import math
import sys
import time
from pathlib import Path

import numpy as np
from koheron import command

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from koheron_examples.dac_upload import DacUpload


class AdcDacDma(DacUpload):
    capacity_words = 64 * 65536

    def __init__(self, client):
        self.n = 2 * self.capacity_words
        self.client = client
        self.dac = np.zeros((self.n))
        self.adc = np.zeros(self.n // 2)

    @command()
    def select_adc_channel(self, channel):
        pass

    @command()
    def set_operation(self, operation):
        pass

    def set_dac(self, warning=False, reset=False):
        if warning:
            if np.max(np.abs(self.dac)) >= 1:
                print('WARNING : dac out of bounds')
        dac_data = np.mod(np.floor(32768 * self.dac), 65536).astype(np.uint32)
        self.set_dac_data(dac_data[::2] + 65536 * dac_data[1::2])

    @command()
    def start_dma(self):
        pass

    @command()
    def stop_dma(self):
        pass

    @command()
    def get_adc_data(self):
        return self.client.recv_array(self.n//2, dtype='uint32')

    def _to_two_complement(self, data):
        # The FPGA adder returns a signed 19-bit sum or difference.
        nbits = 19
        nmax = 2**nbits
        return (np.int32(data % nmax) - nmax/2) % nmax - nmax/2

    @command()
    def wait_dma(self):
        return self.client.recv_bool()

    def get_adc(self):
        if not self.wait_dma():
            raise RuntimeError('DMA transfer failed or timed out')
        data = self.get_adc_data()
        self.adc = self._to_two_complement(data)

    def capture(self):
        self.start_dma()
        try:
            self.get_adc()
            return self.adc
        finally:
            self.stop_dma()

    @command(classname='ClockGenerator')
    def set_reference_clock(self, clkin):
        pass

    @command(classname='Ltc2387')
    def adc_raw_data(self):
        return self.client.recv_array(2, dtype='int32')

    @command(classname='Ltc2387')
    def range_select(self, channel, range):
        pass
