#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Flash (and optionally monitor) the extender: [PORT=/dev/serial/by-id/...] scripts/flash.sh [monitor]
# Without PORT, uses the only ESP32 USB-JTAG serial device attached (refuses if there are several).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -z "${PORT:-}" ]; then
    mapfile -t ports < <(ls /dev/serial/by-id/*Espressif_USB_JTAG* 2>/dev/null || true)
    [ "${#ports[@]}" -eq 1 ] || { echo "Set PORT=/dev/serial/by-id/... (found ${#ports[@]} ESP32 USB-JTAG devices)" >&2; exit 1; }
    PORT="${ports[0]}"
fi
exec "$ROOT/scripts/clean-env.sh" idf.py -C "$ROOT/app" -p "$PORT" flash "$@"
