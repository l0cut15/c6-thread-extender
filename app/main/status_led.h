/*
 * SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */
#pragma once
#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Status indicator on the board's single user LED. Patterns repeat every 2 s:
 *   IDENTIFY   fast blink, 5 Hz             Identify from Apple Home / HA (or `matter` shell)
 *   PAIRING    slow blink, 1 Hz             not commissioned, waiting to be added in Apple Home
 *   DETACHED   two short blinks             commissioned but not attached to the Thread network
 *   CHILD      one short blink              attached as an end device, not (yet) a router
 *   ROUTER     solid on                     Thread router or leader: extending the mesh
 * The Matter on/off attribute (Home switch or BOOT key) turns the CHILD/ROUTER patterns off for
 * dark rooms. PAIRING, DETACHED and IDENTIFY always show. */

/* Writes the label to the Matter serial number (shown in Apple Home and HA) and logs a banner.
 * Call after nvs_flash_init() and before esp_matter::start(). */
void status_label_init(void);
const char *status_label(void);

void status_led_start(void);
void status_led_set_enabled(bool enabled);
void status_led_set_commissioned(bool commissioned);
void status_led_identify(uint16_t seconds); /* 0 stops */

#ifdef __cplusplus
}
#endif
