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
# second menu button: intermediate driving
adb shell input tap $((W * 3 / 4)) $((H * 211 / 720))
sleep 30
adb exec-out screencap -p > report/2-driving.png
# fake the phone being held level, then turned clockwise like a steering wheel (to the right)
adb emu sensor set acceleration 9.81:0:0
sleep 6
adb exec-out screencap -p > report/5-tilt-level.png
adb emu sensor set acceleration 8.5:4.9:0
sleep 6
adb exec-out screencap -p > report/6-tilt-right.png
adb emu sensor set acceleration 9.81:0:0
# cockpit camera, then the night level
adb shell input tap $((W - 161 * H / 720)) $((48 * H / 720))
sleep 5
adb exec-out screencap -p > report/7-cockpit.png
adb shell input keyevent KEYCODE_BACK
sleep 6
adb shell input tap $((W / 4)) $((H * 299 / 720))
sleep 20
adb exec-out screencap -p > report/8-night.png
adb shell input keyevent KEYCODE_BACK
sleep 6
adb shell input tap $((W * 3 / 4)) $((H * 299 / 720))
sleep 20
adb exec-out screencap -p > report/9-motorway.png
# back to menu, then theory practice and answer a question
adb shell input keyevent KEYCODE_BACK
sleep 8
adb shell input tap $((W * 3 / 4)) $((H * 387 / 720))
sleep 8
adb exec-out screencap -p > report/3-topics.png
adb shell input tap $((W / 2)) $((H * 192 / 720))
sleep 8
adb shell input tap $((W / 2)) $((H * 285 / 720))
sleep 3
adb shell input tap $((W / 2)) $((H * 430 / 720))
sleep 6
adb exec-out screencap -p > report/4-question.png
adb logcat -d > report/logcat.txt
{
  echo "Android $(adb shell getprop ro.build.version.release) (API $(adb shell getprop ro.build.version.sdk)), $(adb shell getprop ro.product.model), screen ${W}x${H}"
} > report/device.txt
adb shell pidof $PKG || { echo "APP NOT RUNNING"; exit 1; }
if grep -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|Program linking failed" report/logcat.txt; then exit 1; fi
