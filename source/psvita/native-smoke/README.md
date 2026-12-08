# PlayStation Vita Native SDK Smoke Test

This is a minimal native VitaSDK project. It is separate from Lime, OpenFL, HaxeFlixel, Psych Engine, and the main game's build configuration.

## What it checks

The project compiles a small ARM executable, creates a Vita SELF, and packages it as a VPK using the official VitaSDK CMake helpers.

The program exits immediately when launched. It does not display graphics, initialize audio, read controller input, or run any Sonic 3 FNF Port code.

A successful CI run proves that the selected VitaSDK toolchain can compile and package this isolated native test. It does not prove that Lime, OpenFL, HaxeFlixel, or the full game can run on Vita.

## Requirements

- Linux or WSL2
- CMake 3.16 or newer
- VitaSDK installed and configured
- `VITASDK` pointing to the SDK installation directory

The project uses the official VitaSDK toolchain file and packaging macros.

## Build

From the repository root:

```sh
cmake -S source/psvita/native-smoke -B build/psvita-native-smoke -DCMAKE_TOOLCHAIN_FILE="$VITASDK/share/vita.toolchain.cmake"
cmake --build build/psvita-native-smoke --parallel
```

The generated VPK is expected at:

`build/psvita-native-smoke/sonic3_vita_native_smoke.vpk`

## CI

The workflow `.github/workflows/psvita-native-smoke.yml` builds this test on GitHub Actions and uploads the VPK as an artifact when the build succeeds.

## Current scope

- Native VitaSDK toolchain compilation: pending CI run
- SELF generation: pending CI run
- VPK packaging: pending CI run
- Vita hardware or emulator launch: not tested
- Lime/OpenFL integration: not implemented
- Full game port: not implemented
