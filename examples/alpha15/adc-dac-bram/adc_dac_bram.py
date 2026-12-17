#!/usr/bin/env python
# -*- coding: utf-8 -*-

import time
import math
import numpy as np

from koheron import command

class AdcDacBram(object):
    def __init__(self, client):
        self.client = client
        self.dac_size = self.get_dac_size()
        self.dac = np.zeros((2, self.dac_size))
        self.adc_size = self.get_adc_size()
        self.adc = np.zeros((2, self.adc_size))
        self.dac_clk_fs = 240E6
        self.checked_capture = any(driver['class'] == 'AdcDacBram' and
            any(function['name'] == 'get_adc_checked' for function in driver['functions'])
            for driver in client.commands)

    @command()
    def get_dac_size(self):
        return self.client.recv_uint32()

    @command()
    def get_adc_size(self):
        return self.client.recv_uint32()

    @command()
    def trigger_acquisition(self):
        pass

    def set_dac(self):
        @command()
        def set_dac_data(self, data):
            pass
        # Mask each signed sample before packing so a negative DAC0 sample
        # cannot carry into the upper half of the DAC word.
        words = np.mod(np.floor(32768 * self.dac), 65536).astype(np.uint32)
        set_dac_data(self, words[0] | (words[1] << 16))

    def _to_two_complement(self, data):
        nbits = 18
        nmax = 2**nbits
        return (np.int32(data % nmax) - nmax/2) % nmax - nmax/2

    @command(funcname='get_adc')
    def _get_adc(self, channel):
        return self.client.recv_array(self.adc_size, dtype='uint32')

    @command(funcname='get_adc_checked')
    def _get_adc_checked(self, channel):
        self.client.check_ret_tuple()
        valid = self.client.recv(fmt='?')
        data = np.frombuffer(self.client.recv_all(self.adc_size * 4), dtype='<u4')
        return valid, data

    def get_adc(self, channel):
        if channel not in (0, 1):
            raise ValueError('ADC channel must be 0 or 1')
        if self.checked_capture:
            valid, data = self._get_adc_checked(channel)
            if not valid:
                raise RuntimeError('BRAM acquisition timed out')
        else:
            data = self._get_adc(channel)
        self.adc[channel, :] = self._to_two_complement(data)

    def set_dac_sine(self, ampl, freq):
        t = np.arange(self.dac_size) / self.dac_clk_fs
        f = np.floor(freq * self.dac_size / self.dac_clk_fs) * self.dac_clk_fs / self.dac_size
        self.dac[0, :] = ampl * np.cos(2 * np.pi * f * t)
        self.dac[1, :] = ampl * np.cos(2 * np.pi * f * t + np.pi)
        self.set_dac()

    # IOs

    @command()
    def set_b34_ios(self, value):
        pass

    # For compatibility with ALPHA250 user IOs
    def set_user_ios(self, value):
        self.set_b34_ios(value << 2)

    @command(classname='ClockGenerator')
    def phase_shift(self, shift):
        pass

    @command(classname='ClockGenerator')
    def set_sampling_frequency(self, val):
        pass

    @command(classname='ClockGenerator')
    def set_reference_clock(self, clkin):
        pass

    @command(classname='Ltc2387')
    def adc_raw_data(self, n_avg):
        return self.client.recv_array(2, dtype='int32')

    @command(classname='Ltc2387')
    def adc_data_volts(self, n_avg):
        return self.client.recv_array(2, dtype='float32')

    @command(classname='Ltc2387')
    def enable_adcs(self):
        pass

    @command(classname='Ltc2387')
    def set_testpat(self):
        pass

    @command(classname='Ltc2387')
    def range_select(self, channel, range):
        # range = 0 => 2V
        # range = 1 => 8V
        pass

    @command(classname='Ltc2387')
    def input_range(self, channel):
        return self.client.recv_uint32()

    @command(classname='Ltc2387')
    def clear_testpat(self):
        pass

    @command(classname='Ltc2387')
    def clkout_dec(self):
        pass

    @command(classname='Ltc2387')
    def range_select(self, channel, range):
        pass

    @command(classname='Ltc2387')
    def set_clock_delay(self, channel):
        pass

    @command(classname='Ltc2387')
    def dco_delay_tap(self, channel, tap):
        pass

    @command(classname='Ltc2387')
    def da_delay_tap(self, channel, tap):
        pass

    @command(classname='Ltc2387')
    def db_delay_tap(self, channel, tap):
        pass