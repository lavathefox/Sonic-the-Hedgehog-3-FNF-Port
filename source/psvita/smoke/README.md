# PlayStation Vita Runtime Smoke Test

This is an isolated HaxeFlixel test project. It does not modify or replace the main game's project configuration.

## Purpose

The test checks whether the selected Lime Vita backend can compile and launch a minimal OpenFL/HaxeFlixel application at 960x544 with a 60 FPS target. It draws simple shapes and text to exercise basic window creation and rendering.

A successful build alone does not prove controller input, touch input, audio, storage, suspend/resume, performance, or compatibility with the full game.

## Pinned Haxe libraries

- Haxe 4.3.4
- Lime 8.1.2
- OpenFL 9.3.3
- HaxeFlixel 5.6.1
- lime-vita: backend package required by the Lime Vita target

The project uses the same Lime, OpenFL, and HaxeFlixel versions declared by the repository's Nintendo Switch workflow where applicable. The Vita backend package still needs to be located and verified against these versions before a build can be claimed.

## Build environment

Use Linux or WSL2 with VitaSDK installed and configured. The VitaSDK documentation identifies WSL2 as the recommended Windows setup.

After installing the pinned Haxe libraries and a compatible lime-vita backend, run:

```sh
cd source/psvita/smoke
haxelib run lime build project.xml vita -debug
```

Do not add this target to the main project or its CI workflow until this standalone test builds successfully.

## Current validation status

- Test project files: prepared
- lime-vita package source and version: not yet verified
- Vita compilation: not run
- VPK generation: not available yet
- Hardware or emulator test: not run
