# Nintendo Switch controls

The Switch build is gamepad-only. Every keyboard action has a Joy-Con / Pro Controller equivalent, and the input layer lives in `source/funkin/backend/nx/`.

## Input backends

| File | Role |
| --- | --- |
| `SwitchHid.hx` | Reads the Npad state straight from libnx (`padUpdate`, `padGetButtons`, `padGetStickPos`). Button layout is fixed, so it does not depend on SDL / Lime / Flixel gamepad mappings. |
| `SwitchInput.hx` | Picks the backend, handles sticks, menu repeat, pad loss and the `MobileControls` mirror. |
| `SwitchPads.hx` | Detects Pro Controller and single Joy-Con from the HID style set. |
| `SwitchInputDebug.hx` | Overlay with backend, controller type, raw button bits and held buttons. |

`inputBackend` in `switch_config.json`:

| Value | Behavior |
| --- | --- |
| `auto` | HID. If HID never reports anything while the SDL pad does, it falls back to SDL and logs it. |
| `hid` | HID only. |
| `sdl` | Lime / Flixel gamepad only (previous behavior). |
| `both` | HID and SDL are OR-ed. |

## Eden setup

1. Emulation > Configure > Controls > Player 1.
2. Connected, Controller Type Pro Controller, Input Device Keyboard (or a real gamepad).
3. Map every button, then Apply and OK.

Hold L + R and press MINUS to open the input overlay. It also opens by itself after 10 seconds without any input.

## Default layout

| Action | Switch input |
| --- | --- |
| Note left | D-Pad Left or Y |
| Note down | D-Pad Down or B |
| Note up | D-Pad Up or X |
| Note right | D-Pad Right or A |
| Menu up / down / left / right | D-Pad or Left Stick |
| Accept | A or + |
| Back | B |
| Pause | + |
| Reset | - |

Holding a menu direction repeats it after `menuRepeatDelay` seconds, every `menuRepeatRate` seconds.

## Data Select secret

On the Data Select screen the keyboard code `FunIsInfinite` is replaced by a button sequence:

Right, Right, Up, Up, Down, Down, A

The sequence is mirrored into the same `MobileControls` flags the Android build uses, so the state logic is shared.

## Controller loss

If every controller disconnects while a song is playing, the game opens the pause menu (`pauseOnDisconnect`). With the HID backend the loss is detected from the Npad style set.

## Existing saves

On first launch the note binds are replaced with the Switch defaults only when they still match the stock desktop defaults. Custom rebinds are kept. The reset button in the controls menu restores the Switch defaults.

## switch_config.json

The file is created next to the other Switch data and upgraded in place to `configVersion` 6.

| Key | Default | Meaning |
| --- | --- | --- |
| `inputBackend` | `auto` | `auto`, `hid`, `sdl` or `both`. |
| `swapFaceButtons` | `false` | Swap A/B and X/Y at query time. |
| `swapAB` | `false` | Swap only A and B. |
| `swapXY` | `false` | Swap only X and Y. |
| `stickAsDpad` | `true` | Left Stick also navigates menus. |
| `stickDeadzone` | `0.3` | Stick dead zone (0.05 to 0.9), used by both backends. |
| `menuRepeat` | `true` | Repeat held menu directions. |
| `menuRepeatDelay` | `0.4` | Seconds before the first repeat (0.1 to 1.5). |
| `menuRepeatRate` | `0.09` | Seconds between repeats (0.03 to 0.5). |
| `mirrorMobileCodes` | `true` | Mirror pad input into `MobileControls` flags on states listed in `SwitchInput.mirrorStates`. |
| `pauseOnDisconnect` | `true` | Pause gameplay when all controllers disconnect. |
| `joyConMode` | `auto` | `auto`, `on` or `off` for single Joy-Con handling. |
| `inputDebug` | `false` | Keep the input overlay visible. |

## Button prompts

`SwitchPrompts.press('accept', 'TO CONTINUE')` returns `PRESS A TO CONTINUE` on the Switch and falls back to the keyboard name elsewhere. `InputFormatter.getGamepadName` returns Switch names (A, B, X, Y, L, R, ZL, ZR, +, -) in Switch builds.
