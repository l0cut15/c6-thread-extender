#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Flash the committed firmware in firmware/ without ESP-IDF: [PORT=/dev/serial/by-id/...] scripts/flash-prebuilt.sh [--erase]
# Needs only uv (runs a pinned esptool 5.x) or esptool 5.x on PATH. Checks firmware/SHA256SUMS first.
# --erase wipes the whole flash first (new or reused hardware): pairings and the stored Thread network are lost.
# Without it, the NVS partition (pairings, Thread network) is left as it is.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FW="$ROOT/firmware"
ERASE=0
case "${1:-}" in
    --erase) ERASE=1 ;;
    "") ;;
    *) echo "usage: [PORT=...] $0 [--erase]" >&2; exit 2 ;;
esac

(cd "$FW" && sha256sum --quiet -c SHA256SUMS) || { echo "firmware/ does not match SHA256SUMS" >&2; exit 1; }

if [ -z "${PORT:-}" ]; then
    mapfile -t ports < <(ls /dev/serial/by-id/*Espressif_USB_JTAG* 2>/dev/null || true)
    [ "${#ports[@]}" -eq 1 ] || { echo "Set PORT=/dev/serial/by-id/... (found ${#ports[@]} ESP32 USB-JTAG devices)" >&2; exit 1; }
    PORT="${ports[0]}"
fi

if command -v uvx >/dev/null; then
    ESPTOOL=(uvx --from "esptool>=5,<6" esptool)
elif command -v esptool >/dev/null && esptool version 2>/dev/null | grep -q 'v5\.'; then
    ESPTOOL=(esptool)
else
    echo "Needs uv (https://docs.astral.sh/uv/) or esptool 5.x on PATH (pipx install 'esptool>=5,<6')" >&2
    exit 1
fi

COMMON=(--chip esp32c6 -p "$PORT" -b 460800)
if [ "$ERASE" = 1 ]; then
    "${ESPTOOL[@]}" "${COMMON[@]}" --after no-reset erase-flash
fi
cd "$FW"
# shellcheck disable=SC2046  # flash_args holds the offsets and file names, one pair per line
exec "${ESPTOOL[@]}" "${COMMON[@]}" --before default-reset --after hard-reset write-flash $(cat flash_args)
