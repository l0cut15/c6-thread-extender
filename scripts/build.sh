#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Build the extender firmware: scripts/build.sh [extra idf.py args]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$ROOT/scripts/clean-env.sh" idf.py -C "$ROOT/app" \
    -D SDKCONFIG_DEFAULTS="sdkconfig.defaults;sdkconfig.defaults.c6_thread;sdkconfig.defaults.xiao_ftd" \
    set-target esp32c6 build "$@"
