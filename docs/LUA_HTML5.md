# Lua on HTML5

The browser build runs Lua with fengari, a Lua 5.3 VM written in JavaScript. There's no linc_luajit here and no shim on top of it. Functions are registered straight on the VM with `LuaVM.register`, and scripts call the same function names they do on desktop.

## Files

Everything lives in `source_html5/psychlua`.

| File | What it does |
| --- | --- |
| `LuaVM.hx` | Thin wrapper around fengari: load, call, register, value conversion |
| `WebLua.hx` | Loads scripts, `callAll`, base API (properties, `callMethod`, files, strings) |
| `WebLuaUtils.hx` | Property paths (`boyfriend.x`, `members[2].alpha`), colors, easings, cameras |
| `WebLuaArgs.hx` | Argument reading, and filtering of values that go back to Lua |
| `WebLuaSprites.hx` | `makeLuaSprite`, animations, layering, scaling |
| `WebLuaText.hx` | `makeLuaText` and the text setters |
| `WebLuaTweens.hx` | Tweens, `startTween`, timers and their callbacks |
| `WebLuaCamera.hx` | Shake, flash, fade, scroll, `triggerEvent` |
| `WebLuaInput.hx` | Keyboard, bound controls, mouse, audio |
| `WebLuaSonic.hx` | `sonic*`, `options*`, `stats*`, `log*`, `emitEvent`. Same signatures as desktop |

The full function list is in `docs/LUA_HTML5_API.md`. It's generated, see Tools below.

## Using it

```haxe
WebLua.loadFolder("assets/data/my-song/");  // every .lua in that folder
WebLua.callAll("onCreate");
WebLua.callAll("onUpdate", [elapsed]);
WebLua.syncSongGlobals();                   // curBpm, crochet, stepCrochet, songName
WebLua.closeAll();                          // when the state is destroyed
```

A script can return `Function_Stop`, `Function_StopLua` or `Function_StopAll`, and `callAll` passes that back the same way `callOnLuas` does on desktop.

Nothing calls `WebLua` yet. The HTML5 PlayState has to make the calls above, otherwise the scripts load but no callback ever fires.

Two things that trip people up:

- `getProperty` and friends return nil for anything Lua can't represent (a sprite, a point). Ask for a number, string, bool or table instead, like `getProperty('boyfriend.x')`.
- Tween, timer and sprite tags are global across scripts, so reusing a tag replaces the earlier one.

## fengari on the page

`LuaVM.available()` is only true if `fengari-web.js` was loaded before the game. If your HTML5 template doesn't do that yet, add this to the generated `index.html`:

```html
<script src="https://cdn.jsdelivr.net/npm/fengari-web@0.1.4/dist/fengari-web.js"></script>
```

You can also copy the file into the build so it doesn't depend on a CDN.

## Tools

```bash
python3 tools/list_web_lua_api.py            # regenerate docs/LUA_HTML5_API.md
python3 tools/list_web_lua_api.py --check    # exit 1 if the doc is out of date (handy in CI)
python3 tools/list_web_lua_api.py --compare  # desktop functions with no HTML5 version yet
```

There's a small example script in `docs/examples/html5_demo.lua`.
