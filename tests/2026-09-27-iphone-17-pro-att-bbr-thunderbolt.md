---
id: 2026-09-27-iphone-17-pro-att-bbr-thunderbolt
date: 2026-09-27
phone:
  make: Apple
  model: iPhone 17 Pro (iPhone18,1)   # read over usbmuxd (ideviceinfo -k ProductType); corroborated by bcdDevice=18.01
  os: iOS 27.2                        # read over usbmuxd (ideviceinfo -k ProductVersion)
carrier:
  name: AT&T         # operator-supplied
  network: 5G        # operator-supplied - iOS exposes no adb equivalent to read it from the host
usb:
  vendor_id: "05ac"
  product_id: "12a8"
  driver: ipheth
  bus_speed_mbps: 10000
  negotiated_link_mbps:   # ipheth does not report one - /sys/class/net/<if>/speed is empty
  cable:              # TODO not recorded at test time
link:
  interface: enxb65575abcda3
  ipv4: 172.20.10.5/28
  gateway: 172.20.10.1
  ipv6: true
  mtu: 1500
  mtu_max: 1500
tcp:
  congestion_control: bbr
  slow_start_after_idle: 0
  mtu_probing: 1
results:
  single_stream_mbps: [144.9, 178.1, 167.3]
  parallel_4_aggregate_mbps: 431.1
  rtt_ms:
    min: 17.589
    avg: 19.914
    max: 21.734
    mdev: 1.587
  errors: 0   # RX+TX delta across the pass; all cumulative counters 0 -> 0
  drops: 0    # RX+TX delta across the pass; all cumulative counters 0 -> 0
verdict: good
---

# iPhone 17 Pro on AT&T 5G - BBR, Thunderbolt port

A routine speed check, taken three weeks after the
[2026-09-08 BBR/Thunderbolt passes](2026-09-08-iphone-17-pro-att-bbr-thunderbolt.md)
on the same handset, now on iOS 27.2 rather than 27.0. It is the fastest
iPhone 17 Pro pass in the log on every standard measure.

## Setup

The phone enumerated as `2-1` on `0000:00:0d.0` / `usb2`, the Thunderbolt
controller, at bus **10000** (port `location=0x80000201`). `ideviceinfo`
returned `iPhone18,1`. `wlo1` was `DOWN` and `ip route show default` named the
tether, so every transfer went over it.

Single-stream figures were captured from curl's `speed_download` at one
decimal place, so they carry less precision than the three-decimal figures in
earlier records. The RTT figures are full precision from `ping`.

## Observations

Single-stream **144.9 / 178.1 / 167.3 Mbps**, a 1.23x spread (mean 163.4).
Parallel-4 aggregated **431.1 Mbps**, 2.42x the best single. RTT averaged
19.9 ms with `mdev` 1.59 ms.

This is the flat-spread, high-aggregate shape that reads as a per-flow limit,
and on this handset it has already been shown not to be one. Per the README
rule, one long transfer was run before writing it down: a **single 32 MB
transfer reached 395.8 Mbps**, 92% of the 4-stream aggregate. One flow fills
the link; the 8 MB figures are the transfer-size startup cost measured on
2026-09-06, not a cap. That 32 MB run is outside the standard pass and is not
in the frontmatter.

Against earlier passes on this handset and port, the aggregate is up from
282-361 Mbps to 431 Mbps and average RTT down from 27-37 ms to 19.9 ms. Three
weeks, an iOS point release and whatever the radio was doing at the time all
changed together, so this record cannot say which of them is responsible.

`mdev` of 1.59 ms is the lowest for this handset in the log. The ping ran on an
idle link, so it describes the radio's jitter, not queueing under load, and
says nothing either way about bufferbloat.

## Issues

None. Zero errors, zero drops, no interface bounce or route change across the
pass.

## Follow-ups

- `usb.cable` was not noted at test time.
- The RTT was measured idle only. A ping under the parallel load would show
  whether BBR holds `mdev` down when the queue is actually being exercised.
