---
id: 2026-09-27-iphone-16e-google-fi-bbr
date: 2026-09-27
phone:
  make: Apple
  model: iPhone 16e (iPhone17,5)   # read over usbmuxd (ideviceinfo -k ProductType); corroborated by bcdDevice=17.05
  os: iOS 27.2                     # read over usbmuxd (ideviceinfo -k ProductVersion)
carrier:
  name: Google Fi     # operator-confirmed; corroborated by a 2607:fb90::/32 delegation
  network: 5G         # operator-supplied as "should be 5G" - not read from the device, iOS exposes no adb equivalent
usb:
  vendor_id: "05ac"
  product_id: "12a8"
  driver: ipheth
  bus_speed_mbps: 480   # device ceiling - BOS lists a USB 2.0 Extension and no SuperSpeed capability
  negotiated_link_mbps:   # ipheth does not report one
  cable:              # TODO not recorded at test time - port 3-2 on controller 0000:00:14.0, location 0x80000201
link:
  interface: enx925f7a841529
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
  single_stream_mbps: [47.764, 90.277, 81.522]
  parallel_4_aggregate_mbps: 157.586
  rtt_ms:           # ping -4, NOT the standard ping - the standard one resolved to IPv6 and lost 80%; see Issues
    min: 25.758
    avg: 34.842
    max: 41.138
    mdev: 6.351
  errors: 0   # RX+TX delta across the pass; all cumulative counters 0 -> 0
  drops: 0    # RX+TX delta across the pass; all cumulative counters 0 -> 0
verdict: good
---

# iPhone 16e on Google Fi - BBR, iOS 27.2

Taken minutes after the
[iPhone 17 Pro pass](2026-09-27-iphone-17-pro-att-bbr-thunderbolt.md) the same
day, when the operator swapped handsets. It is the first 16e record since the
[2026-09-06 CUBIC pass](2026-09-06-iphone-16e-google-fi-cubic.md) and the first
on iOS 27.2.

## Setup

The phone enumerated as `3-2` on controller `0000:00:14.0` at bus **480**. That
is this device's own ceiling, not a cable fault: the BOS descriptor carries two
capabilities, a USB 2.0 Extension and nothing SuperSpeed, the same finding the
[CUBIC record](2026-09-06-iphone-16e-google-fi-cubic.md) made on a different
port. `wlo1` was `DOWN` and the default route named the tether.

The interface came up as `enx925f7a841529`, the same name as on 2026-09-06.

## Observations

Single-stream **47.764 / 90.277 / 81.522 Mbps**, a 1.89x spread (mean 73.2).
Parallel-4 aggregated **157.586 Mbps**, 1.75x the best single.

Against this handset's earlier BBR passes on 2026-09-05 - aggregates 228 and
167.4, best singles 119 and 91.0 - this sits at the low end of that range, not
outside it. It is well above the CUBIC pass (79.9 aggregate), but that record
differs in congestion control, iOS version and three weeks of radio, so the
comparison does not isolate anything.

The 1.89x spread is wide for BBR on this handset (1.11x and 1.37x on
2026-09-05). It comes almost entirely from the first transfer; the other two
are within 11% of each other. One slow opener is not enough to call a
pattern.

The aggregate is 33% of the 480 Mbps bus, well below the ~300 Mbps where the
USB 2.0 ceiling starts to bite, so the bus is not the limit here.

## Issues

**The standard RTT measurement failed.** `ping -c5 speed.cloudflare.com`
resolved to IPv6 (`2606:4700:7::da`) and received 1 of 5 replies. Run as part
of the pass it printed nothing at all; run twice more afterwards, 80% loss both
times. Immediately afterwards, same connection:

| target | loss | min / avg / max / mdev |
|---|---|---|
| speed.cloudflare.com over IPv6 | 80% | one reply, 44.7 ms |
| speed.cloudflare.com over IPv4 | 0% | 25.758 / 34.842 / 41.138 / 6.351 ms |
| gateway 172.20.10.1 | 0% | 0.594 / 0.691 / 0.764 / 0.078 ms |

The tether hop is clean and IPv4 to the same host is clean, so the loss is on
the IPv6 path beyond the phone - carrier, or ICMPv6 rate limiting somewhere
upstream. The downloads were not visibly affected. The frontmatter RTT is the
IPv4 row, which differs from every other record in the log in address family;
treat it as comparable with caution.

No earlier record reports loss on the standard ping, including the three
earlier 16e passes on this carrier.

## Follow-ups

- Re-run `ping -6` on another handset on Google Fi to separate a carrier IPv6
  problem from something specific to this phone or this session.
- `usb.cable` was not noted at test time.
- The README baseline says `ping -c5 speed.cloudflare.com` without an address
  family, so which one it measures depends on the host's resolver preference.
  Worth pinning to `-4` or `-6` if this recurs.
