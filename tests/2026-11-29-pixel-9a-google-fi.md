---
id: 2026-11-29-pixel-9a-google-fi
date: 2026-11-29
phone:
  make: Google        # adb (ro.product.manufacturer)
  model: Pixel 9a     # adb (ro.product.model); matches the USB iProduct string
  os: Android 17      # adb (ro.build.version.release), build DP11.261030.003
carrier:
  name: Google Fi     # adb - gsm.operator.alpha and gsm.sim.operator.alpha both "Google Fi" (slot 2); iso-country us, isroaming false
  network: 5G SA      # adb gsm.network.type "Unknown,NR_SA" (slot 2), identical before and after the transfers
usb:
  vendor_id: "18d1"
  product_id: "4eec"  # NCM+ADB composite - USB debugging on, the state the transfers ran in
  driver: cdc_ncm
  bus_speed_mbps: 5000
  negotiated_link_mbps: 3750
  cable:              # TODO not recorded at test time - trained SuperSpeed, so USB 3 rated; port 2-1 (Thunderbolt 4 controller 00:0d.0)
link:
  interface: enx72a3ced174ed
  ipv4: 10.121.109.21/24
  gateway: 10.121.109.196
  ipv6: true          # 2607:fb90::/32 delegation
  mtu: 1500
  mtu_max: 1500
ntb:
  rx_max: 16384
  tx_max: 16384
  device_max_in: 16384
  device_max_out: 16384
  tx_timer_usecs: 400
tcp:
  congestion_control: bbr
  slow_start_after_idle: 0
  mtu_probing: 1
results:
  single_stream_mbps: [26.417, 51.137, 40.554]   # run 1 over IPv4, runs 2-3 over IPv6 - see Issues
  parallel_4_aggregate_mbps: 73.466              # 23.704 + 19.261 + 15.346 + 15.156, all IPv6
  rtt_ms:             # resolved to IPv6 (2606:4700:7::da), 5/5 replies
    min: 43.869
    avg: 48.946
    max: 54.630
    mdev: 3.633
  errors: 0   # RX+TX delta across the pass; all counters 0 -> 0
  drops: 0    # RX+TX delta across the pass; all counters 0 -> 0
verdict: usable
---

# Pixel 9a on Google Fi - 5G SA, back on a US exit

First Pixel 9a record since
[2026-09-06](2026-09-06-pixel-9a-att-superspeed.md), and the first on Google Fi
since [2026-09-05](2026-09-05-pixel-9a-google-fi-retest.md). It is also the
first on a SuperSpeed bus with this SIM and the first on build DP11.261030.003.

## Setup

The phone enumerated as `2-1` at bus **5000**, on the Thunderbolt 4
controller (`00:0d.0`). The tether came up as `cdc_ncm` on `enx72a3ced174ed`
at a negotiated 3750 Mbps. NTB buffers were already at the device's advertised
maxima (16384 both ways), so there was nothing to raise.

Minutes before the pass, the tether's public IPv4 address geolocated to
**London, GB, on AS35120 (Working Group Two)**, with an average RTT of about
2.8 s to the test host and no global IPv6 address. It then moved to a
**US exit on AS21928 (T-Mobile USA)** and picked up a `2607:fb90::` address.
Just before the pass, a three-packet ping still averaged 148.7 ms. The pass
itself ran on the US exit.

adb was `unauthorized` at first. The operator accepted the RSA prompt before
the pass, and the interface name, address and default route were unchanged
afterwards. The radio read `NR_SA` on slot 2 immediately before and after the
transfers. The adb server was stopped during the transfers.

`wlo1` was **up**, with its own default route at metric 20600 behind the
tether's 100. To keep traffic off Wi-Fi, every transfer and the ping were bound
to the tether with `curl --interface` / `ping -I`. The endpoint and transfer
size are the README baseline.

The pass ran 18:50:40-18:50:54 UTC and received 59.1 MB on the interface.

## Observations

Single-stream **26.417 / 51.137 / 40.554 Mbps**, a 1.94x spread (mean 39.37).
Parallel-4 aggregated **73.466 Mbps**, 1.44x the best single and 1.87x the
single mean.

RTT was flat: avg 48.946 ms, `mdev` 3.633 ms.

The shape fits none of the README's five cases cleanly:

- The spread is wide with a flat RTT, which in the rubric points to congestion
  control collapsing on radio loss. The host is already on BBR, though, the
  fix that case prescribes.
- The aggregate is 1.44x the best single: neither close to single (WAN-limited)
  nor far above it (per-flow).
- Bus and bufferbloat are ruled out. The aggregate is 1.5% of a 5000 Mbps bus,
  and `mdev` is low.

The slowest single is the only one that ran over IPv4. The other two ran over
IPv6, so part of the spread may come from the address family. One sample
cannot separate that from ordinary radio variation.

Against the [2026-09-05 Fi retest](2026-09-05-pixel-9a-google-fi-retest.md)
(28.5 / 20.3 / 7.5, aggregate 5.05, on a 480 bus), this pass is far better, and
it avoids that record's aggregate collapse. Bus, OS build, radio state and
eleven weeks all differ, so the comparison isolates nothing.

## Issues

- **Mixed address families.** curl picked IPv4 (`172.66.0.218`) for single
  run 1 and IPv6 (`2606:4700:7::da`) for every later transfer. The ping also
  resolved to IPv6. Unlike the
  [iPhone 16e pass](2026-09-27-iphone-16e-google-fi-bbr.md) on this carrier,
  IPv6 ping was clean, with 0% loss.
- **Wi-Fi was up.** Binding to the interface makes the numbers
  tether-only, but this is the first Pixel record taken that way instead of
  with `wlo1` down.

## Follow-ups

- Re-run once the link has been on the US exit for longer. It had moved from a
  London exit minutes earlier, and the pre-pass RTT was three times the in-pass
  figure.
- Pin the address family (`curl -4` / `-6`) for a pass, to see whether the
  IPv4 run being slowest is repeatable.
- `usb.cable` was not noted at test time.
