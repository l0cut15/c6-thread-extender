#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Copy the current build into firmware/ for committing: scripts/build.sh && scripts/release.sh
# Writes the images, flash_args (offsets and flat file names), SHA256SUMS and BUILD.txt.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/app/build"
FW="$ROOT/firmware"
[ -f "$BUILD/flash_args" ] || { echo "No build: run scripts/build.sh first" >&2; exit 1; }
[ -z "$(git -C "$ROOT" status --porcelain -- app boards)" ] || { echo "app/ or boards/ has uncommitted changes: commit them first" >&2; exit 1; }

rm -rf "$FW"; mkdir -p "$FW"
{
    head -1 "$BUILD/flash_args"
    tail -n +2 "$BUILD/flash_args" | while read -r off path; do
        cp "$BUILD/$path" "$FW/$(basename "$path")"
        echo "$off $(basename "$path")"
    done
} > "$FW/flash_args"

app="$(tail -1 "$FW/flash_args" | cut -d' ' -f2)"
desc="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["project_name"], d["project_version"], sep="\n")' "$BUILD/project_description.json")"
{
    echo "image:       $app"
    echo "source:      $(git -C "$ROOT" rev-parse HEAD) ($(git -C "$ROOT" log -1 --format=%cs))"
    echo "esp-idf:     $(git -C "$ROOT/esp-idf" describe --tags --always)"
    echo "esp-matter:  $(git -C "$ROOT/esp-matter" rev-parse --short HEAD)"
    echo "built:       $(date -u +%Y-%m-%dT%H:%MZ)"
    echo "project:     $(echo "$desc" | sed -n 1p) $(echo "$desc" | sed -n 2p)"
    echo "chip:        esp32c6, 4 MB flash"
} > "$FW/BUILD.txt"
(cd "$FW" && sha256sum -- *.bin flash_args > SHA256SUMS)
echo "firmware/ updated:"; cat "$FW/BUILD.txt"
