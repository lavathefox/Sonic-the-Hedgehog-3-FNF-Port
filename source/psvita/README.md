# PlayStation Vita Port

This directory contains isolated experiments for the PlayStation Vita port. None of these experiments changes the main game's build configuration.

## Current status

The main game uses custom Lime and hxcpp components for some targets. The Nintendo Switch implementation cannot be assumed to work on Vita.

Lime 8.1.2 declares a Vita target using the `lime-vita` handler and conditionally requests a Haxelib dependency with that name. However, a compatible public `lime-vita` package source could not be verified in the Haxelib listing or GitHub repository search during this investigation. The declaration in Lime's `include.xml` is not proof that a compatible backend is currently available.

A public legacy candidate exists: [KubsHD/lime-vita](https://github.com/KubsHD/lime-vita). It is a full Lime fork, not a separate `lime-vita` Haxelib package. Its `haxelib.json` identifies it as Lime 7.9.1, while this project uses Lime 8.1.2 and OpenFL 9.3.3. Its latest Vita-specific commit found during research is from May 25, 2022.

The legacy Vita platform target hardcodes VitaSDK tool paths, invokes native compilation with Vita-specific flags, copies Lime assets, expects Vita templates, and attempts VPK packaging. It also has unfinished or placeholder behavior, including a no-op run method. It is not safe to install as a drop-in replacement for the project's Lime version.

## Isolated experiments

### HaxeFlixel smoke project

`smoke/` contains a small HaxeFlixel scene intended to test basic rendering. It is not connected to a verified Vita backend and cannot currently produce a Vita build.

### Native VitaSDK smoke project

`native-smoke/` contains a minimal C application using the official VitaSDK CMake toolchain and VPK packaging helpers. It is intentionally independent of Lime, OpenFL, HaxeFlixel, and Psych Engine.

The workflow `.github/workflows/psvita-native-smoke.yml` attempts to build this native test on GitHub Actions and upload its VPK. A successful workflow would validate the VitaSDK toolchain and packaging path only. The test program exits immediately; it does not render graphics or run game code.

## Required porting work

1. Get the isolated native VitaSDK smoke test to compile and package successfully in CI.
2. Add a visible native graphics test using a verified Vita graphics library.
3. Locate a compatible `lime-vita` package or adapt the legacy Lime 7.9.1 implementation to the project's Lime version.
4. Compare Lime, hxcpp, SDL, audio, graphics, input, storage, and lifecycle requirements before integrating the backend.
5. Build a minimal OpenFL/Lime application for Vita.
6. Integrate HaxeFlixel only after the minimal Lime application works.
7. Port and validate the full game, then test the VPK on hardware or a compatible emulator.

## Build requirements

The official VitaSDK documentation recommends Linux or WSL2. The native smoke project uses the SDK's `vita.toolchain.cmake` and `vita.cmake` files. The first kernel-only test successfully compiled and packaged a VPK in GitHub Actions. It has since been expanded to use libvita2d for a visible 960x544 graphics test and controller input; that expanded build is awaiting its CI result. See [VitaSDK](https://vitasdk.org/) and [official samples](https://github.com/vitasdk/samples).

No successful Vita compilation, VPK artifact, emulator launch, or hardware test is claimed until the corresponding CI or runtime result is available.
