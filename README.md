# c6-thread-extender

Matter-over-Thread **FTD router** on a Seeed XIAO ESP32-C6. Its only job is to extend the Apple Thread
network's coverage: it is commissioned through Apple Home, which gives it the Thread dataset, and it then
acts as a Thread router. It must stay on mains or USB power.

Part of the [c5-otbr](https://github.com/l0cut15/c5-otbr) project (see its spec, "ESP32-C6 router builds").

## Firmware

- Based on esp-matter `examples/light` (extended colour light). Home shows it as a light, and its
  on/off switches the status LED's normal patterns (see below).
- `CONFIG_OPENTHREAD_FTD=y`: router-eligible. `CONFIG_OPENTHREAD_CLI=y` exposes the OpenThread CLI on the console as `matter esp ot_cli <command>`.
- Board `boards/xiao_esp32c6`: LED GPIO15 (active low), BOOT key GPIO9 (hold 5 s to factory-reset),
  RF switch GPIO3 = LOW (enable), GPIO14 = LOW (onboard antenna), set before the radio starts.
- Commissioning uses esp-matter's test credentials (see "Pairing code" below).

## Status indicator and label

Each unit has a **label** `EXT-xxxx`: the last two bytes of its MAC (for example `EXT-1A2B`).
It is logged in a banner at boot and stored as the Matter **serial number**, so it appears under the
accessory's details in Apple Home and on the device page in HA. Write it on the case.

The user LED (yellow, next to USB-C) repeats a 2-second pattern:

| LED | Meaning |
| --- | --- |
| Fast blink (5 Hz) | **Identify**: triggered from Apple Home ("Identify accessory") or HA |
| Slow blink (1 Hz) | Not commissioned: ready to add in Apple Home |
| Two short blinks | Commissioned but not attached to the Thread network |
| One short blink | Attached as a child: not a router (yet) |
| Solid on | **Thread router or leader**: extending the mesh, as intended |

Turning the accessory "off" in Home (or a short press of BOOT) hides the child and router patterns for dark rooms.
Pairing, detached and identify always show. Holding BOOT for 5 s factory-resets the unit.

## Pairing code

| | |
| --- | --- |
| Manual pairing code | **3497-011-2332** |
| QR payload | `MT:Y.K9042C00KA0648G00` |

The code is **hardcoded, not generated per device**. `CONFIG_EXAMPLE_COMMISSIONABLE_DATA_PROVIDER=y` and
`CONFIG_EXAMPLE_DAC_PROVIDER=y` compile in the Matter SDK's test values:

| Value | Setting |
| --- | --- |
| Setup passcode | 20202021 |
| Discriminator | 3840 |
| Vendor / product ID | 0xFFF1 / 0x8000 (test IDs reserved for development) |
| Device attestation certificate | SDK test certificate. Apple Home warns that the accessory is uncertified; accept the warning |

The firmware encodes the manual code and the QR payload from these values at boot. Both are printed on the
console while the unit is not commissioned.

Consequences:
- Every unit flashed with this firmware has the same code. While pairing, units are told apart only by
  their Bluetooth address, so power only one uncommissioned unit at a time.
- The code is public, because it is the default for every Matter example. A unit can be claimed by anyone in
  Bluetooth range, but only while it is in pairing mode (slow blink). Once it is commissioned, pairing again
  needs your Home or a factory reset (hold BOOT for 5 s).
- Per-device codes would need a factory-data partition generated with `esp-matter-mfg-tool`. It is not done;
  it would still use the test certificate.

## Dependencies

Every dependency is pinned, so a fresh clone builds the same firmware:

| Dependency | Pinned by | Version |
| --- | --- | --- |
| ESP-IDF | git submodule `esp-idf/` | v6.0.2 (`7101770d`) |
| OpenThread, NimBLE, lwIP, mbedTLS | bundled with ESP-IDF | as shipped in v6.0.2 |
| esp-matter | git submodule `esp-matter/` | `release/v1.6.1` @ `af09616d` |
| connectedhomeip (Matter SDK) | esp-matter's own submodule | `0998b87d` (the commit esp-matter 1.6.1 pins) |
| Registry components (`espressif/button`, `espressif/led_strip`, `espressif/mdns`, …) | `app/dependencies.lock` (IDF Component Manager) | exact versions in the lock file |
| Python | `uv` | 3.12. connectedhomeip's pip constraints do not resolve on 3.13 or later |

To update a dependency, change the submodule commit or run
`scripts/clean-env.sh idf.py -C app update-dependencies`. Rebuild, then commit the new `dependencies.lock` with the
change.

## Build and flash

Always use the scripts. They run in a clean environment, because a shell with IDF 5.5 active breaks the v6.0 tools.

```bash
git clone --recurse-submodules --shallow-submodules git@github.com:l0cut15/c6-thread-extender.git
cd c6-thread-extender
(cd esp-matter/connectedhomeip/connectedhomeip && ./scripts/checkout_submodules.py --platform esp32 linux --shallow)
scripts/clean-env.sh install      # once
scripts/build.sh
scripts/flash.sh monitor          # PORT=/dev/serial/by-id/... to override
```

## Commission and check

The unit needs no computer to pair. A USB-C phone charger is enough to power it, so pair it where it will live,
within Thread range of the Apple TV or another Thread router.

1. Power it on. A slow blink (1 Hz) means it is ready to pair. (On the bench, the console also prints the codes.)
2. On an iPhone signed in to the Home: Apple Home → **+** → Add Accessory → More options / enter code →
   **3497-011-2332**. Stay within a few metres: pairing uses Bluetooth. Accept the uncertified-accessory warning.
   Pairing fails if the unit cannot reach a Thread border router.
3. Watch the LED: one short blink (child), then **solid** within about 2 minutes (router).
4. Place it where both floors overlap. Aim for an average RSSI better than −75 dBm to its neighbours.

## Share to Home Assistant (optional)

In Apple Home, open the accessory's settings → **Turn On Pairing Mode** and copy the code. In HA: Settings →
Devices & services → Add integration → **Matter** → enter the code.

HA's Matter Server rejects the SDK test certificate unless **`enable_test_net_dcl`** is turned on in the Matter
Server add-on's configuration. Without it, pairing fails right after the attestation step ("failed to add device").

## Check that it is routing

**Without the board (from a border router):** the c5-otbr border router's REST API can query every Thread node.
This is read-only and changes nothing on the network:

```bash
BR=http://<border router address>
curl -s -X POST $BR/api/actions -H 'Content-Type: application/vnd.api+json' \
  -d '{"data":[{"type":"updateDeviceCollectionTask","attributes":{"maxAge":30,"maxRetries":2,"deviceCount":30,"timeout":60}}]}'
curl -s $BR/api/devices        # each node's extAddress and role; the extender should be "router"
```

For link quality, send a `getNetworkDiagnosticTask` to the extender's RLOC16 with
`"types":["route","childTable","connectivity"]` and read `$BR/api/diagnostics`. `linkQualityIn/Out` of 3 is the best.

**On the console** (USB; opening the port resets the board, which then rejoins on its own):

```text
matter esp ot_cli state             # router
matter esp ot_cli neighbor table    # link quality (LQI) and RSSI to each neighbour
matter esp ot_cli router table      # routers and next hops
matter esp ot_cli child table       # end devices using it as their parent
```

## Verified (2026-12-09)

Deployed unit, checked from the border router: role **router**; direct links to the leader (the Apple TV), the
C5 border router and a third router, each with link quality 3/3 in both directions; one sleepy end device uses it
as its parent.

Console check on the bench (`matter esp ot_cli state` → `router`; neighbour table): C5 border router −40 dBm,
third router −57 dBm, Apple TV −89 dBm. That is the desk position; the deployed position is better placed for the
Apple TV.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| Two short blinks for minutes | Commissioned but cannot hear the Thread network. Move it closer to a router |
| One short blink that never turns solid | Attached as a child but not promoted; normal for up to ~2 min. If it lasts, the network may already have enough routers nearby |
| Apple Home "setting up" for a long time | The device is often already commissioned; give it 2 min, then look for the accessory in Home |
| HA "failed to add device" | Turn on `enable_test_net_dcl` in the Matter Server add-on (see above) |
| Start over | Hold BOOT for 5 s (factory reset), remove the accessory from Home, pair again |

## License

Apache License 2.0; see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE). The application is derived from esp-matter's
`light` example (Public Domain / CC0) and the board support from esp-matter's device HAL (Apache-2.0). Files changed
from upstream carry a "Modified for c6-thread-extender" notice. Built with ESP-IDF and esp-matter (Apache-2.0).
