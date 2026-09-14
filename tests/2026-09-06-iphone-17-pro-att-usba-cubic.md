---
id: 2026-09-06-iphone-17-pro-att-usba-cubic
date: 2026-09-06
phone:
  make: Apple
  model: iPhone 17 Pro (iPhone18,1)
  os: iOS 27.0 # build 24A5430a
carrier:
  name: AT&T # operator-supplied; corroborated by 2600:382::/32 delegation
  network: # TODO not obtainable - iOS exposes no equivalent of gsm.network.type
usb:
  vendor_id: "05ac"
  product_id: "12a8"
  driver: ipheth
  bus_speed_mbps: 480
  negotiated_link_mbps: # TODO ipheth does not report one - /sys/class/net/<if>/speed returns EINVAL
  cable: "USB-A to USB-C" # tested on USB-A port 3-3
link:
  interface: enxb65575abcda3
  ipv4: 172.20.10.5/28
  gateway: 172.20.10.1
  ipv6: true
  mtu: 1500
  mtu_max: 1500
tcp:
  congestion_control: cubic
  slow_start_after_idle: 1
  mtu_probing: 0
results:
  single_stream_mbps: [104.676, 113.036, 99.101]
  parallel_4_aggregate_mbps: 181.118
  rtt_ms:
    min: 27.296
    avg: 38.556
    max: 56.079
    mdev: 9.897
  errors: 0 # RX+TX delta across pass; cumulative RX 0, TX 0
  drops: 0 # RX+TX delta across pass; cumulative RX 0, TX 0
verdict: good
---

# iPhone 17 Pro on AT&T — USB-A under CUBIC

## Setup

Measured 2026-09-06, 09:11:47–09:11:55 EDT. First measurement session of the day
and the eighth overall pass for this iPhone 17 Pro (`iPhone18,1`). This is the
**first session measuring this handset under CUBIC**, with the host's default TCP
stack configuration (`slow_start_after_idle=1`, `mtu_probing=0`), following seven
previous sessions run under BBR on 2026-09-05.

Connected via the USB-A to USB-C cable into the USB-A receptacle (port `3-3`).
The handset bound `ipheth` on interface `enxb65575abcda3` with IPv4 `172.20.10.5/28`
and gateway `172.20.10.1`. Global IPv6 prefix was delegated within `2600:382::/32`
(corroborating the AT&T carrier). Wi-Fi (`wlp0s20f3`) remained down, and the
tether was confirmed as the sole default route before, during, and after the
measurement pass.

The device's BOS descriptor continues to advertise SuperSpeed and SuperSpeedPlus
(10 Gb/s) capability, while the USB bus enumerated at 480 Mbps (USB 2.0).
Pre-test interface counters were completely clean (0 errors, 0 drops).

## Observations

Three sequential single-stream transfers and four concurrent parallel transfers
used the standard Cloudflare endpoint (`https://speed.cloudflare.com/__down?bytes=8000000`).
All seven transfers completed successfully with HTTP 200, exit code 0, and
exactly 8,000,000 bytes transferred.

Single-stream runs:
- Run 1: 104.676 Mbps (0.611s)
- Run 2: 113.036 Mbps (0.566s)
- Run 3: 99.101 Mbps (0.646s)
- Spread: **1.14x** (mean: 105.604 Mbps)

Four concurrent parallel streams:
- Stream 1: 42.947 Mbps
- Stream 2: 42.153 Mbps
- Stream 3: 57.021 Mbps
- Stream 4: 38.997 Mbps
- Aggregate: **181.118 Mbps** (1.60x best single, 1.71x mean single; 1.46x stream max:min)

RTT (`ping -c5 speed.cloudflare.com` immediately post-transfers):
- 27.296 / 38.556 / 56.079 / 9.897 ms min/avg/max/mdev, 0% packet loss.

Link counters:
- RX: 44,574 packets across the pass, 0 errors, 0 drops (cumulative: 0 errors, 0 drops).
- TX: 12,121 packets across the pass, 0 errors, 0 drops (cumulative: 0 errors, 0 drops).

### Analysis against the rubric

1. **Single-stream did not collapse under CUBIC.** On the Pixel 9a, CUBIC collapsed
   the single-stream floor to 15 Mbps (7.8x spread) because packet loss was
   misinterpreted as congestion. Here on AT&T with `ipheth`, single-stream was
   tight (1.14x spread) and robust, averaging 105.6 Mbps. In fact, Run 2's
   **113.036 Mbps is the highest single-stream transfer recorded on this handset
   to date** (surpassing the previous 103 Mbps BBR peak).
2. **High aggregate throughput.** The 181.118 Mbps aggregate beats the previous
   USB-A BBR retest ([153.656 Mbps](2026-09-05-iphone-17-pro-att-usba-retest.md))
   and nearly matches the morning C-to-C BBR baseline ([178 Mbps](2026-09-05-iphone-17-pro-att.md)
   and [185.460 Mbps](2026-09-05-iphone-17-pro-att-retest.md)).
3. **No severe bufferbloat.** On the Motorola razr 2024, CUBIC increased RTT jitter
   eightfold (mdev from 2.1 to 16.5 ms). Here, jitter remained modest at 9.897 ms
   on a 38.556 ms average (comparable to 6.7–9.4 ms under BBR), with zero packet loss.
4. **Clean bus.** As with all previous iPhone 17 Pro passes across four cables and
   three ports, interface errors and drops remained at zero.

## Issues

`carrier.network` remains unobtainable on iOS, as usbmuxd exposes no counterpart
to Android's `gsm.network.type`. Left blank per methodology rather than inferred.

`negotiated_link_mbps` returns EINVAL on `ipheth` netdevs, which is normal for this
driver.

## Follow-ups

- Perform a back-to-back BBR pass on this same USB-A configuration to isolate the
  congestion control impact from time-of-day cell variation.
- The test of plugging a fixed USB 3 flash drive into port `3-3` remains the open
  hardware check to definitively separate host port capabilities from cable wiring.
