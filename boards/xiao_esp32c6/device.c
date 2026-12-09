// SPDX-FileCopyrightText: 2021 Espressif Systems (Shanghai) CO LTD
// SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
// SPDX-License-Identifier: Apache-2.0
//
// Modified for c6-thread-extender (2026): derived from esp-matter device_hal/device/esp32c6_devkit_c,
// adapted for the Seeed XIAO ESP32-C6 (mono status LED, RF switch).
//
// Seeed Studio XIAO ESP32-C6 board support for esp-matter device_hal.
//   User LED : GPIO15, active low: the status indicator (board_status_led_*)
//   BOOT key : GPIO9, active low (short press toggles, long press factory-resets)
//   RF switch: GPIO3 must be LOW to enable it; GPIO14 LOW selects the onboard antenna
//              (HIGH selects the U.FL connector). Set in xiao_rf_switch_init().

#include <iot_button.h>
#include <button_gpio.h>
#include <driver/gpio.h>
#include <led_driver.h>

#define LED_GPIO_PIN      GPIO_NUM_15
#define LED_CHANNEL       0
#define BUTTON_GPIO_PIN   GPIO_NUM_9
#define RF_SWITCH_EN_PIN  GPIO_NUM_3
#define RF_ANT_SELECT_PIN GPIO_NUM_14

led_driver_config_t led_driver_get_config()
{
    led_driver_config_t config = {
        .gpio = LED_GPIO_PIN,
        .channel = LED_CHANNEL,
        .output_invert = true,
    };
    return config;
}

button_gpio_config_t button_driver_get_config()
{
    button_gpio_config_t config = {
        .gpio_num = BUTTON_GPIO_PIN,
        .active_level = 0,
    };
    return config;
}

// Called first thing in app_main, before the 802.15.4 radio starts.
void board_status_led_init(void)
{
    const gpio_config_t io = {
        .pin_bit_mask = 1ULL << LED_GPIO_PIN,
        .mode = GPIO_MODE_OUTPUT,
    };
    gpio_config(&io);
    gpio_set_level(LED_GPIO_PIN, 1);       // off (active low)
}

void board_status_led_set(bool on)
{
    gpio_set_level(LED_GPIO_PIN, on ? 0 : 1);
}

void board_rf_switch_init(void)
{
    const gpio_config_t io = {
        .pin_bit_mask = (1ULL << RF_SWITCH_EN_PIN) | (1ULL << RF_ANT_SELECT_PIN),
        .mode = GPIO_MODE_OUTPUT,
    };
    gpio_config(&io);
    gpio_set_level(RF_SWITCH_EN_PIN, 0);   // enable RF switch
    gpio_set_level(RF_ANT_SELECT_PIN, 0);  // onboard ceramic antenna
}
