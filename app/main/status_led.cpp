/*
 * SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */
#include "status_led.h"

#include <stdio.h>
#include <string.h>

#include <esp_log.h>
#include <esp_mac.h>
#include <esp_timer.h>
#include <freertos/FreeRTOS.h>
#include <freertos/task.h>
#include <nvs.h>
#include <sdkconfig.h>

#include <esp_openthread.h>
#include <esp_openthread_lock.h>
#include <openthread/thread.h>

extern "C" void board_status_led_init(void);
extern "C" void board_status_led_set(bool on);

static const char *TAG = "status";

#define TICK_MS     100
#define CYCLE_TICKS 20 /* 2 s */

static volatile bool s_enabled = true;
static volatile bool s_commissioned = false;
static volatile int64_t s_identify_until_us = 0;
static char s_label[16] = "EXT-????";

enum pattern { PAT_IDENTIFY, PAT_PAIRING, PAT_DETACHED, PAT_CHILD, PAT_ROUTER };
static const char *const k_pattern_names[] = {"identify", "pairing", "detached", "child", "router"};

static otDeviceRole read_thread_role(void)
{
    otDeviceRole role = OT_DEVICE_ROLE_DISABLED;
    /* Lock first: it fails cleanly until the OpenThread platform is up (started after esp_matter::start). */
    if (esp_openthread_lock_acquire(pdMS_TO_TICKS(20))) {
        role = otThreadGetDeviceRole(esp_openthread_get_instance());
        esp_openthread_lock_release();
    }
    return role;
}

static pattern current_pattern(otDeviceRole role)
{
    if (esp_timer_get_time() < s_identify_until_us) {
        return PAT_IDENTIFY;
    }
    if (!s_commissioned) {
        return PAT_PAIRING;
    }
    switch (role) {
    case OT_DEVICE_ROLE_ROUTER:
    case OT_DEVICE_ROLE_LEADER:
        return PAT_ROUTER;
    case OT_DEVICE_ROLE_CHILD:
        return PAT_CHILD;
    default:
        return PAT_DETACHED;
    }
}

static bool led_on(pattern p, int tick)
{
    switch (p) {
    case PAT_IDENTIFY: return (tick & 1) == 0;
    case PAT_PAIRING:  return (tick % 10) < 5;
    case PAT_DETACHED: return tick == 0 || tick == 3;
    case PAT_CHILD:    return s_enabled && tick == 0;
    case PAT_ROUTER:   return s_enabled;
    }
    return false;
}

static void status_task(void *)
{
    int tick = 0;
    otDeviceRole role = OT_DEVICE_ROLE_DISABLED;
    pattern last = PAT_PAIRING;
    bool first = true;
    while (true) {
        if (tick % 5 == 0) {
            role = read_thread_role();
        }
        pattern p = current_pattern(role);
        if (first || p != last) {
            ESP_LOGI(TAG, "%s: %s (thread role: %s)", s_label, k_pattern_names[p], otThreadDeviceRoleToString(role));
            last = p;
            first = false;
        }
        board_status_led_set(led_on(p, tick));
        tick = (tick + 1) % CYCLE_TICKS;
        vTaskDelay(pdMS_TO_TICKS(TICK_MS));
    }
}

void status_label_init(void)
{
    uint8_t mac[6] = {0};
    esp_read_mac(mac, ESP_MAC_BASE);
    snprintf(s_label, sizeof(s_label), "EXT-%02X%02X", mac[4], mac[5]);

    /* Matter BasicInformation.SerialNumber is read from chip-factory/serial-num, falling back to
     * the test serial number. Write the label there so Apple Home and HA show it. */
    char serial[32];
    snprintf(serial, sizeof(serial), "%s-%02X%02X%02X%02X%02X%02X", s_label, mac[0], mac[1], mac[2], mac[3], mac[4],
             mac[5]);
    nvs_handle_t h;
    if (nvs_open_from_partition(CONFIG_CHIP_FACTORY_NAMESPACE_PARTITION_LABEL, "chip-factory", NVS_READWRITE, &h) ==
        ESP_OK) {
        char cur[32] = {0};
        size_t len = sizeof(cur);
        if (nvs_get_str(h, "serial-num", cur, &len) != ESP_OK || strcmp(cur, serial) != 0) {
            nvs_set_str(h, "serial-num", serial);
            nvs_commit(h);
        }
        nvs_close(h);
    } else {
        ESP_LOGW(TAG, "could not open chip-factory NVS namespace; serial number stays default");
    }

    ESP_LOGI(TAG, "==================================================");
    ESP_LOGI(TAG, "  Device label : %s", s_label);
    ESP_LOGI(TAG, "  Serial number: %s", serial);
    ESP_LOGI(TAG, "  Base MAC     : %02x:%02x:%02x:%02x:%02x:%02x", mac[0], mac[1], mac[2], mac[3], mac[4], mac[5]);
    ESP_LOGI(TAG, "==================================================");
}

const char *status_label(void)
{
    return s_label;
}

void status_led_start(void)
{
    board_status_led_init();
    xTaskCreate(status_task, "status_led", 3072, nullptr, 2, nullptr);
}

void status_led_set_enabled(bool enabled)
{
    s_enabled = enabled;
}

void status_led_set_commissioned(bool commissioned)
{
    s_commissioned = commissioned;
}

void status_led_identify(uint16_t seconds)
{
    s_identify_until_us = seconds ? esp_timer_get_time() + (int64_t)seconds * 1000000 : 0;
}
