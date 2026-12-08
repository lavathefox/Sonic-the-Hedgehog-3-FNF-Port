# PlayStation Vita Port

This directory contains the isolated starting point for the PlayStation Vita port.

## Current status

The repository currently targets desktop, mobile, HTML5, iOS, and Nintendo Switch. The Switch implementation uses custom Lime and hxcpp forks and cannot be treated as a Vita backend.

The Lime 8.1.2 source already declares a Vita target using the `lime-vita` handler and conditionally requests a Haxelib dependency named `lime-vita`. However, the actual package source and a version compatible with this project have not been verified.

A public legacy candidate has been located: [KubsHD/lime-vita](https://github.com/KubsHD/lime-vita). It contains a Vita platform target, Vita build templates, native build configuration, and VPK packaging commands. It is a full Lime fork, not the separate `lime-vita` Haxelib package requested by Lime 8.1.2.

Its `haxelib.json` identifies it as Lime 7.9.1, while this project uses Lime 8.1.2 and OpenFL 9.3.3. Its latest Vita-specific commit found during research is from May 25, 2022. It must not be installed as a drop-in replacement without compatibility work.

The legacy Vita target also contains assumptions that need review, including a hardcoded VitaSDK path, SDL-based native compilation, and a fixed set of Vita linker libraries. Its build process has not been tested with this repository.

## Project configuration

The initial platform constants are defined in `PSVitaConfig.hx`. They describe the Vita display dimensions and target frame rate. They do not provide native input, audio, graphics, storage, or system APIs.

The isolated smoke project is only a starting point for testing the display and rendering path. It is not currently connected to a verified Lime Vita backend and cannot yet produce a Vita build.

## Required porting work

1. Locate and verify the actual `lime-vita` package requested by Lime 8.1.2, or decide to adapt the legacy Lime 7.9.1 Vita implementation.
2. Compare the legacy Vita platform implementation and build templates with Lime 8.1.2 before porting any code.
3. Verify Haxe, hxcpp, SDL, VitaSDK, and native library compatibility.
4. Build a minimal OpenFL/Lime application for Vita before integrating HaxeFlixel or the full game.
5. Implement and test Vita-specific input, touchscreen, rear touchpad, audio, graphics, storage, and lifecycle support.
6. Add Vita-specific project definitions and a CI workflow only after the minimal runtime builds successfully.
7. Package and validate a VPK on a Vita or a compatible emulator.

## Build requirements

VitaSDK must be installed and configured. The legacy fork currently hardcodes `/usr/local/vitasdk/bin` in its platform build code, so that path must be made configurable or matched by the build environment.

No Vita build target, successful compilation, or VPK output is claimed by this scaffold.
