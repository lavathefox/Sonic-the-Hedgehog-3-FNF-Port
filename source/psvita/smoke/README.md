# PlayStation Vita Runtime Smoke Test

This is an isolated HaxeFlixel test project. It does not modify or replace the main game's project configuration.

## Purpose

The test scene is intended to check basic window creation and rendering at 960x544 with a 60 FPS target. It is not yet connected to a verified Vita toolchain.

A successful build alone would not prove controller input, touch input, audio, storage, suspend/resume, performance, or compatibility with the full game.

## Project dependencies

- Haxe 4.3.4 (provisional; must be checked against the selected Vita toolchain)
- Lime 8.1.2
- OpenFL 9.3.3
- HaxeFlixel 5.6.1

## Vita backend status

Lime 8.1.2 declares a Vita target that expects a handler and Haxelib dependency named `lime-vita`. The actual package source and a compatible version have not yet been verified.

The public candidate found during research is [KubsHD/lime-vita](https://github.com/KubsHD/lime-vita). It is a full Lime fork whose Haxelib metadata identifies it as Lime 7.9.1. It is not the separate `lime-vita` package requested by Lime 8.1.2.

Because this repository uses Lime 8.1.2, the smoke project is not yet wired to a verified backend. Do not run a Vita build command against the current dependency set and assume it is supported. The next step is to locate the actual package or adapt the legacy backend separately.

## Build environment

Use Linux or WSL2 with VitaSDK installed and configured. The legacy fork currently expects VitaSDK tools under `/usr/local/vitasdk/bin`.

No Vita build command is provided yet because the current smoke project and the available legacy backend have not been made compatible.

## Current validation status

- Test scene and project files: prepared
- Lime 8.1.2 Vita target declaration: confirmed
- Compatible `lime-vita` package source: not verified
- Public legacy fork: located (Lime 7.9.1)
- Backend compatibility with this project: not verified
- Haxe/hxcpp compatibility: not verified
- Vita compilation: not run
- VPK generation: not run
- Hardware or emulator test: not run
