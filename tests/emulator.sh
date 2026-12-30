#!/bin/bash
# Installs the APK on the CI emulator, opens the menu and a driving session, and checks the logs.
set -x
PKG=com.mhrayhan.portugaldriving
mkdir -p report
adb install -r build/PortugalDrivingMaster.apk || exit 1
sleep 90
adb logcat -c
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 45
adb exec-out screencap -p > report/1-menu.png
size=$(python3 -c "import struct;d=open('report/1-menu.png','rb').read(24);print(*struct.unpack('>II',d[16:24]))")
read W H <<< "$size"
# the TOWN card
adb shell input tap $((W * 3 / 10)) $((H * 600 / 720))
sleep 30
adb exec-out screencap -p > report/2-driving.png
adb emu sensor set acceleration 8.5:4.9:0
sleep 6
adb exec-out screencap -p > report/3-tilt-right.png
adb emu sensor set acceleration 9.81:0:0
# back to the menu, then theory practice
adb shell input keyevent KEYCODE_BACK
sleep 8
adb shell input tap $((159 * H / 720)) $((H * 174 / 720))
sleep 8
adb exec-out screencap -p > report/4-topics.png
adb logcat -d > report/logcat.txt
{
  echo "Android $(adb shell getprop ro.build.version.release) (API $(adb shell getprop ro.build.version.sdk)), $(adb shell getprop ro.product.model), screen ${W}x${H}"
} > report/device.txt
adb shell pidof $PKG || { echo "APP NOT RUNNING"; exit 1; }
if grep -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|Program linking failed" report/logcat.txt; then exit 1; fi
