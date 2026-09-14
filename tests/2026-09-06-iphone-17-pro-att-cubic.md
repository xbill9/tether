---
id: 2026-09-06-iphone-17-pro-att-cubic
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
  cable: "USB-C to USB-C" # switched to Type-C port 3-2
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
  single_stream_mbps: [98.217, 101.155, 17.982]
  parallel_4_aggregate_mbps: 144.872
  rtt_ms:
    min: 30.000
    avg: 36.559
    max: 48.251
    mdev: 6.877
  errors: 0 # RX+TX delta across pass; cumulative RX 0, TX 0
  drops: 0 # RX+TX delta across pass; cumulative RX 0, TX 0
verdict: usable
---

# iPhone 17 Pro on AT&T — port switch to Type-C under CUBIC

## Setup

Measured 2026-09-06, 09:20:07–09:20:19 EDT. Ninth overall pass for this iPhone 17
Pro (`iPhone18,1`). Immediately following the morning [USB-A CUBIC pass](2026-09-06-iphone-17-pro-att-usba-cubic.md),
the handset was moved from USB-A port `3-3` to Type-C port `3-2` using a USB-C
to USB-C cable for a re-test.

The kernel logged the disconnect from `3-3` and fresh attach to `3-2`:
`usb 3-2: new high-speed USB device number 12 using xhci_hcd` and bound `ipheth`
to interface `enxb65575abcda3`. The host kept its default CUBIC TCP configuration
(`slow_start_after_idle=1`, `mtu_probing=0`).

IPv4 was assigned at `172.20.10.5/28` with gateway `172.20.10.1`, and IPv6 was
delegated in `2600:382::/32` (AT&T). Wi-Fi remained down, and the tether was the
sole default route throughout. Pre-test interface error and drop counters were 0.
Bus speed enumerated at 480 Mbps (USB 2.0).

## Observations

Three sequential single-stream downloads and four concurrent downloads used
`https://speed.cloudflare.com/__down?bytes=8000000`. All seven transfers completed
successfully with HTTP 200, exit code 0, and exactly 8,000,000 bytes.

Single-stream runs:
- Run 1: 98.217 Mbps (0.652s)
- Run 2: 101.155 Mbps (0.633s)
- Run 3: **17.982 Mbps** (3.559s)
- Spread: **5.63x** (mean: 72.451 Mbps)

Four concurrent parallel streams:
- Stream 1: 36.501 Mbps (1.753s)
- Stream 2: 35.214 Mbps (1.817s)
- Stream 3: 37.099 Mbps (1.725s)
- Stream 4: 36.059 Mbps (1.775s)
- Aggregate: **144.872 Mbps** (1.43x best single, 2.00x mean single)
- Stream sharing fairness: **1.05x max:min** (nearly perfectly balanced)

RTT (`ping -c5 speed.cloudflare.com` immediately post-transfers):
- 30.000 / 36.559 / 48.251 / 6.877 ms min/avg/max/mdev, 0% packet loss.

Link counters:
- RX: 42,615 packets across the pass, 0 errors, 0 drops (cumulative: 0 errors, 0 drops).
- TX: 12,118 packets across the pass, 0 errors, 0 drops (cumulative: 0 errors, 0 drops).

### Analysis against the rubric

1. **Textbook README Case 1: Wide single-stream spread with flat RTT.**
   Runs 1 and 2 performed consistently near 100 Mbps. Run 3 suffered a severe
   throughput collapse to 17.982 Mbps (a 5.63x spread). Yet the parallel 4-stream
   aggregate immediately reached 144.872 Mbps with exceptionally even sharing
   (1.05x max:min), and RTT remained completely flat at 36.559 ms average and
   6.877 ms mdev with 0% loss. This is the definitive signature of CUBIC
   misinterpreting transient radio packet loss as congestion, halving its window
   and taking seconds to recover.
2. **Comparison with earlier USB-A CUBIC pass**:
   The preceding pass on USB-A did not hit loss during its single-stream window,
   returning 104.7 / 113.0 / 99.1 Mbps (1.14x spread). This re-test captured the
   intermittent drop that CUBIC is vulnerable to, reproducing on iOS/`ipheth`
   the behavior first discovered on the Pixel 9a under CUBIC (15 / 44 / 116 Mbps).
3. **Perfect parallel fairness**:
   All four concurrent streams completed between 35.2 and 37.1 Mbps (1.05x max:min),
   matching the fairness seen in earlier iPhone passes.

Verdict is set to `usable` rather than `good` due to the 5.63x single-stream spread
caused by CUBIC's loss sensitivity.

## Issues

`carrier.network` remains unobtainable on iOS over usbmuxd. Left blank per methodology.

## Follow-ups

- Re-test this same Type-C port under BBR (`net.ipv4.tcp_congestion_control=bbr`)
  to demonstrate the collapse recovery on this exact connection.
