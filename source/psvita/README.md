# PlayStation Vita Port

This directory is the isolated starting point for PlayStation Vita-specific code.

## Current status

The repository currently targets desktop, mobile, HTML5, iOS, and Nintendo Switch. The Switch implementation uses custom Lime and hxcpp forks and cannot be treated as a Vita backend.

The upstream Lime project declares a community Vita target through the `lime-vita` package. This project does not yet include that package, a verified Vita-compatible hxcpp toolchain, or a Vita build workflow.

## Project configuration

The initial platform constants are defined in `PSVitaConfig.hx`. They describe the Vita display dimensions and target frame rate. They do not provide native input, audio, graphics, storage, or system APIs.

## Required porting work

1. Verify and pin a maintained `lime-vita` implementation compatible with this project's Lime and Haxe versions.
2. Verify a compatible hxcpp toolchain and native runtime libraries for VitaSDK.
3. Build a minimal OpenFL/Lime application for Vita before integrating the game.
4. Implement and test Vita-specific input, touchscreen, rear touchpad, audio, graphics, storage, and lifecycle backends.
5. Add Vita-specific project definitions and a CI workflow only after the minimal runtime builds successfully.
6. Package and validate a VPK on a Vita or a compatible emulator.

## Build requirements

VitaSDK must be installed and configured through the `VITASDK` environment variable. Its package manager, `vdpm`, provides the native libraries and tools needed by Vita homebrew projects.

No Vita build target or VPK output is claimed by this initial scaffold.
