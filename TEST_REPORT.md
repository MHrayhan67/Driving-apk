# Test report (30 December 2026)

Device: Android 14 (API 34) emulator, x86_64, 2400x1080, ANGLE graphics, on GitHub Actions.

Passed
- APK build and signature verification.
- Automated logic test (headless, not on Android): the car drives in all four modes, reverse is refused while moving, speeding is penalised, practice and exam run to the end.
- Emulator: install, launch, main menu, intermediate driving scene renders, theory topics, answering one question (Bangla text renders).

Not tested
- A physical phone.
- Driving by touch (wheel, pedals, gears), sound, night and parking scenes on Android, performance.
- Most penalties (red light, roundabout, crossings, collisions, parking) have no automated test.

Known limit: on the emulator's older SwiftShader graphics mode the 3D scene did not render (shader limit). It rendered with ANGLE.
The `test-report` branch holds the screenshots.
