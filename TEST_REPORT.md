# Test report, version 0.4 (31 December 2026)

Device: Android 14 (API 34) emulator, x86_64, 2400x1080, ANGLE graphics, on GitHub Actions.

Passed
- APK build and signature verification.
- Automated logic tests (headless, not on Android): car drives in all five modes, reverse refused while moving, speeding, lane warning, off-road detection, motorway joining, STOP sign, game over at 0 points, tilt steering sign, Portugal and Europe theory practice, exam and rule book.
- Emulator: install, launch, menu, town, cockpit, night and motorway scenes render, Europe theory topics, simulated right tilt turns the steering wheel right.

Not tested
- A physical phone for 0.4 (only the owner's feedback on earlier versions).
- Settings switches, sliders and button presses by real touch.
- Actual vibration and sound output, multi-finger driving, driving a whole route, performance and heat on a phone.
- Red light, roundabout, pedestrian crossing, collision, parking and several other rules have no automated test.

Screenshots are on the `test-report` branch.
