#!/usr/bin/env python
# -*- coding: utf-8 -*-

from koheron import command

class Decimator(object):
    def __init__(self, client):
        self.client = client
        self.n_pts = 8192
        self.fs = 15e6 / (2048 * 2)  # ADC rate divided by CIC and FIR decimation

    @command()
    def get_fifo_occupancy(self):
        return self.client.recv_uint32()

    @command()
    def get_fifo_length(self):
        return self.client.recv_uint32()

    @command()
    def reset_fifo(self):
        pass

    @command()
    def read_adc(self):
        return self.client.recv_array(self.n_pts, dtype='int32', check_type=False)

