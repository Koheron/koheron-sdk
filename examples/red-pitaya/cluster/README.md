# Cluster of synchronized Red Pitayas

Supply four distinct board addresses in chain order, starting with the board
that provides the clock. The test resolves all four names to IPv4 addresses
and checks for duplicates before connecting. It changes clock, trigger and
output settings on all four boards.

```sh
make test CFG=examples/red-pitaya/cluster/stemlab-125-14.mk HOST=rp1.local,rp2.local,rp3.local,rp4.local
```

https://www.koheron.com/blog/2016/11/29/red-pitaya-cluster
