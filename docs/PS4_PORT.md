# PlayStation 4 Port

This is a **homebrew** port. It needs a PS4 that can run unsigned code (a jailbroken console) and it is installed as a fake-signed `.pkg`. Publishing on the PlayStation Store would go through Sony's developer program, which isn't covered here.

The build uses the [OpenOrbis PS4 Toolchain](https://github.com/OpenOrbis/OpenOrbis-PS4-Toolchain) (clang, lld, musl, libc++, SDL-PS4, `create-fself`, `create-gp4` and `PkgTool.Core`).

## What is and isn't done

There is **no public Haxe/Lime/hxcpp backend for the PS4** (checked in December 2026). Lime-NX and hxcpp-nx exist for the Switch, but nothing equivalent exists for Orbis. This repository now has everything around that gap, but the engine only runs on the console once a `lime-orbis` fork exists.

| Part | State |
|---|---|
| `ps4` / `PS4_BUILD` defines, paths, window, Lua, crash log in `project.xml` and `source/` | done |
| OpenOrbis install, cross-compile smoke test, Lua 5.1 for Orbis, `eboot.bin` + `.pkg` packaging, verification | done |
| GitHub Actions workflow with a toolchain job and a game job | done |
| **Lime backend for Orbis** (windowing, GL, audio, gamepad on top of SDL-PS4) | **missing, this is the real work** |
| **hxcpp toolchain for Orbis** (builds hxcpp's runtime with the `ORBIS_*` flags from `setup/ps4/orbis_env.sh`) | **missing** |

> The scripts were written without access to a PS4 or to the OpenOrbis binaries. The flags for `create-fself`, `create-gp4` and `PkgTool.Core` follow the OpenOrbis samples as I know them, so run the `Toolchain` job first: it tells you right away if a flag changed in the release you got. Test on real hardware.

## Files

| Path | What it is |
|---|---|
| `.github/workflows/ps4.yml` | `toolchain` job (always runs), `build-ps4` job (runs when `LIME_ORBIS_REPO` is set) and `release` job (tags `v*`) |
| `ps4/ps4_config.env` | title, title ID, content ID and versions used for `param.sfo` |
| `ps4/sce_sys/icon0.png` | 512x512 icon made from `art/icons/iconOG.png` |
| `setup/ps4_toolchain.sh` | downloads the OpenOrbis Linux release and exports `OO_PS4_TOOLCHAIN` |
| `setup/ps4/orbis_env.sh` | clang/lld flags (`ORBIS_*`) and the `orbis_fself` / `orbis_pkgtool` helpers; source it from any build script |
| `setup/ps4_check.sh` | checks IDs against `project.xml`, icon size, package/folder names and the toolchain |
| `setup/ps4_smoke.sh` + `setup/ps4/smoke/main.cpp` | compiles, links and signs a tiny C++ program to prove the pipeline works |
| `setup/ps4_lua.sh` | builds `liblua5.1.a` for Orbis (interpreter, no JIT) into `export/ps4-deps` |
| `setup/ps4_package.sh` | `param.sfo` -> `eboot.bin` -> `.gp4` -> `.pkg`, plus a loose zip |
| `setup/ps4_verify.sh` | checks the SELF (`4f153d1d`) and PKG (`7f434e54`) headers and sizes |
| `source/funkin/backend/orbis/PS4Runtime.hx` | creates `/data/Sonic3-FNF-Port/{mods,saves,crash,logs,shaderCrashes}` and writes uncaught errors to `crash/` |

## Defines

| Define | Comes from | When to use it |
|---|---|---|
| `ps4` | the Lime Orbis fork (`lime build project.xml ps4`) | `project.xml` conditions |
| `PS4_BUILD` | `project.xml` | **use this one in Haxe code** (`#if (mobile \|\| PS4_BUILD)`) |
| `CONSOLE_BUILD` | `project.xml` | already set for Switch and PS4, gamepad-only behavior |

## Paths on the console

| What | Path |
|---|---|
| Game files (assets, inside the `.pkg`) | `/app0/assets/...` |
| Saves, mods, crash and logs | `/data/Sonic3-FNF-Port/...` |

`PlatformUtil.toFileSystemPath` and `toWritablePath` already do this mapping. Copy your mods to `/data/Sonic3-FNF-Port/mods` over FTP.

## Building the Lime/hxcpp backend

What the fork has to do, based on what OpenOrbis provides:

1. Build hxcpp's runtime and the Haxe-generated C++ with `$ORBIS_CXX $ORBIS_CXXFLAGS` and link with `$ORBIS_LD $ORBIS_LDFLAGS $ORBIS_CRT ... $ORBIS_LIBS`. The result is an ELF named `Sonic3Funkin` in `export/<type>/ps4/bin/` next to an `assets/` folder (`ps4_package.sh` expects both).
2. Implement Lime's window, GL context, audio and gamepad on SDL-PS4 plus OpenOrbis' OpenGL/piglet support, the same way Lime-NX does it on libnx.
3. Link `$ORBIS_DEPS/lib/liblua5.1.a` for `linc_luajit` (the workflow exports `ORBIS_DEPS`).

Set these repository variables (Settings > Secrets and variables > Actions > Variables) to turn the game job on:

| Variable | Meaning |
|---|---|
| `LIME_ORBIS_REPO` | git URL of the Lime fork with the `ps4` target (required) |
| `LIME_ORBIS_REF` | branch, tag or commit (optional) |
| `HXCPP_ORBIS_REPO` | git URL of a patched hxcpp (optional, stock hxcpp otherwise) |
| `HXCPP_ORBIS_REF` | branch, tag or commit (optional) |

## Suggested order of work

1. Push this and run the **Build PS4** workflow. The `toolchain` job must pass (it produces a signed `eboot.bin` from C++ and a `liblua5.1.a`). Fix any flag mismatch in `setup/ps4/orbis_env.sh` or `setup/ps4_package.sh`.
2. Install the smoke `eboot.bin` on the console (loose or inside a package) to confirm the console runs what the pipeline produces.
3. Get a plain Lime "hello world" running with the Orbis backend before touching this project.
4. Point `LIME_ORBIS_REPO` at that fork and get the game compiling. Fix compile errors, there will be some.
5. Run on hardware, then check audio, gamepad (Cross is accept by default, nothing is swapped like on Switch), saves and the Lua stages.
6. Performance: the PS4 CPU is weak at single-thread, so keep `MULTITHREADED_LOADING` off, avoid expensive shaders and test the FPS overlay.
7. Video: `hxvlc` has no Orbis build, keep `VIDEOS_ALLOWED` off.

## Building locally (Linux)

```bash
sudo apt install clang lld llvm zip unzip curl python3 dotnet-sdk-8.0
bash setup/ps4_toolchain.sh ~/openorbis
export OO_PS4_TOOLCHAIN=~/openorbis/toolchain
export DOTNET_ROLL_FORWARD=Major

bash setup/ps4_check.sh
bash setup/ps4_smoke.sh
bash setup/ps4_lua.sh

haxelib run lime rebuild ps4
haxelib run lime build project.xml ps4
bash setup/ps4_package.sh export/release/ps4/bin Sonic3-FNF-Port dist
```
