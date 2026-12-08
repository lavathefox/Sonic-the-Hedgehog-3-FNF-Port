# PlayStation Vita Port

This directory contains the isolated starting point for the PlayStation Vita port.

## Current status

The repository currently targets desktop, mobile, HTML5, iOS, and Nintendo Switch. The Switch implementation uses custom Lime and hxcpp forks and cannot be treated as a Vita backend.

A public Lime Vita fork has now been located: [KubsHD/lime-vita](https://github.com/KubsHD/lime-vita). It contains a Vita platform target, Vita build templates, native build configuration, and VPK packaging commands.

This is a legacy fork, not a standalone `lime-vita` Haxelib package. Its `haxelib.json` identifies it as Lime 7.9.1, while this project uses Lime 8.1.2 and OpenFL 9.3.3. Its latest Vita-specific commit found during research is from May 25, 2022. It must not be installed as a drop-in replacement without compatibility work.

The Vita target in that fork also contains assumptions that need review, including a hardcoded VitaSDK path, SDL-based native compilation, and a fixed set of Vita linker libraries. Its build process has not been tested with this repository.

## Project configuration

The initial platform constants are defined in `PSVitaConfig.hx`. They describe the Vita display dimensions and target frame rate. They do not provide native input, audio, graphics, storage, or system APIs.

The isolated smoke project is only a starting point for testing the display and rendering path. It is not currently connected to the legacy Lime Vita fork and cannot yet produce a Vita build.

## Required porting work

1. Compare the Vita fork's Lime 7.9.1 platform implementation with the Lime 8.1.2 source used by this project.
2. Decide whether to adapt the Vita target to Lime 8.1.2 or temporarily test the complete legacy fork in a separate environment.
3. Verify Haxe, hxcpp, SDL, VitaSDK, and native library compatibility.
4. Build a minimal OpenFL/Lime application for Vita before integrating HaxeFlixel or the full game.
5. Implement and test Vita-specific input, touchscreen, rear touchpad, audio, graphics, storage, and lifecycle support.
6. Add Vita-specific project definitions and a CI workflow only after the minimal runtime builds successfully.
7. Package and validate a VPK on a Vita or a compatible emulator.

## Build requirements

VitaSDK must be installed and configured. The legacy fork currently hardcodes `/usr/local/vitasdk/bin` in its platform build code, so that path must be made configurable or matched by the build environment.

No Vita build target, successful compilation, or VPK output is claimed by this scaffold.
