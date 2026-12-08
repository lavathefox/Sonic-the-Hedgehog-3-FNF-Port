# PlayStation Vita Native SDK Smoke Test

This is a minimal native VitaSDK graphics and controller test. It is separate from Lime, OpenFL, HaxeFlixel, Psych Engine, and the main game's build configuration.

## What it checks

The project compiles a native ARM executable, creates a Vita SELF, and packages it as a VPK using the official VitaSDK CMake helpers.

When launched on a Vita, it initializes libvita2d, draws a 960x544 test screen, reads the controller, and exits when START is pressed.

This test does not run Sonic 3 FNF Port code. It does not validate Lime, OpenFL, HaxeFlixel, Psych Engine, game assets, audio playback, save data, or the full game's performance.

## Requirements

- Linux or WSL2
- CMake 3.16 or newer
- VitaSDK installed and configured
- `VITASDK` pointing to the SDK installation directory
- The VitaSDK `libvita2d` package

The project uses the official VitaSDK toolchain file, Vita CMake helpers, and libvita2d.

## Build

From the repository root:

```sh
vdpm install libvita2d
cmake -S source/psvita/native-smoke -B build/psvita-native-smoke -DCMAKE_TOOLCHAIN_FILE="$VITASDK/share/vita.toolchain.cmake"
cmake --build build/psvita-native-smoke --parallel
```

The generated VPK is expected at:

`build/psvita-native-smoke/sonic3_vita_native_smoke.vpk`

## CI

The workflow `.github/workflows/psvita-native-smoke.yml` installs VitaSDK and libvita2d, builds this test on GitHub Actions, and uploads the VPK as an artifact when the build succeeds.

## Current scope

- Native VitaSDK toolchain compilation: passed in CI for the earlier kernel-only test
- SELF generation: passed in CI for the earlier kernel-only test
- VPK packaging: passed in CI for the earlier kernel-only test
- libvita2d graphics build: pending CI run
- Controller input on hardware: not tested
- Vita hardware or emulator launch: not tested
- Lime/OpenFL integration: not implemented
- Full game port: not implemented
