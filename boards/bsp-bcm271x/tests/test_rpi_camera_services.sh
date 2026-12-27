#!/bin/sh
set -eu

. "$(dirname "$0")/../files/etc/init.d/rpi-camera-services"

calls=''
sensor_present=false

service_installed() { return 0; }
camera_present() { "$sensor_present"; }
log() { :; }
camera_interface() { echo ahwlan; }
iface_ipaddr() { echo 192.0.2.1; }
iface_is_up() { return 0; }

start_managed_service() { calls="$calls start:$1"; }
stop_managed_service() { calls="$calls stop:$1"; }

# A headless boot leaves MediaMTX available for an on-demand start.
start
test "$calls" = ' stop:camera-onvif-server'

# A network interface event must leave a headless node's SRT transfer alone.
calls=''
reload
test "$calls" = ' stop:camera-onvif-server'

sensor_present=true
calls=''
start
test "$calls" = ' start:mediamtx start:camera-onvif-server'
