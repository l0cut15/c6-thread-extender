#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Run a command in a clean environment with only this repo's ESP-IDF (v6.0.2) and esp-matter (v1.6.1).
# Needed because an IDF 5.5 shell (e.g. the `idf-556` / `set-matter` aliases) leaks IDF_PATH,
# IDF_PYTHON_ENV_PATH and 5.5 toolchains on PATH, which breaks the v6.0 installer and builds.
# It also pins Python 3.12 (see below).
#   scripts/clean-env.sh install        # one-time: IDF tools for esp32c6 + esp-matter bootstrap
#   scripts/clean-env.sh idf.py build   # any command, with both SDKs exported
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Python 3.12: connectedhomeip pins typing-extensions==4.8.0, but on Python >= 3.13 pydantic >= 2.8 needs
# typing-extensions >= 4.12.2, so pip cannot resolve the esp32 requirements (checked with uv: 3.11/3.12
# resolve, 3.13/3.14 fail). Get it with: uv python install 3.12
PY312="$(uv python find 3.12 2>/dev/null)" || { echo "Python 3.12 not found: run 'uv python install 3.12'" >&2; exit 1; }
PYDIR="$(dirname "$PY312")"
exec env -i HOME="$HOME" USER="${USER:-}" LANG="${LANG:-C.UTF-8}" TERM="${TERM:-dumb}" \
    PATH="$PYDIR:/usr/local/bin:/usr/bin:/bin" ROOT="$ROOT" \
    bash -c '
set -e
cd "$ROOT"
if [ "${1:-}" = install ]; then
    ./esp-idf/install.sh esp32c6
    . ./esp-idf/export.sh > /dev/null
    cd esp-matter && ./install.sh --no-host-tool
    exit 0
fi
. ./esp-idf/export.sh > /dev/null
export ESP_MATTER_PATH="$ROOT/esp-matter"
. ./esp-matter/export.sh > /dev/null
export IDF_CCACHE_ENABLE=1
exec "$@"
' bash "$@"
