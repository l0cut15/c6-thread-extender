# SPDX-FileCopyrightText: 2021 Espressif Systems (Shanghai) CO LTD
# SPDX-FileCopyrightText: 2026 c6-thread-extender contributors
# SPDX-License-Identifier: Apache-2.0
# Modified for c6-thread-extender (2026): derived from esp-matter device_hal/device/esp32c6_devkit_c.
# Seeed Studio XIAO ESP32-C6 board definition for esp-matter's device_hal.
# device_type is an absolute path so device_hal/device/CMakeLists.txt compiles our device.c
# without modifying the esp-matter submodule.
cmake_minimum_required(VERSION 3.5)
if (NOT ("${IDF_TARGET}" STREQUAL "esp32c6"))
    message(FATAL_ERROR "xiao_esp32c6 requires IDF_TARGET=esp32c6")
endif()

SET(device_type     "${CMAKE_CURRENT_LIST_DIR}")
# The user LED is the status indicator (app/main/status_led.cpp), so the Matter light
# endpoint gets the no-op LED driver.
SET(led_type        hollow_led)
SET(button_type     iot)

SET(extra_components_dirs_append "$ENV{ESP_MATTER_PATH}/device_hal/led_driver"
                                 "$ENV{ESP_MATTER_PATH}/device_hal/button_driver/iot_button")
