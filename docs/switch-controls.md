# Nintendo Switch controls

The Switch build is gamepad-only. Every keyboard action has a Joy-Con / Pro Controller equivalent, and the input layer lives in `source/funkin/backend/nx/SwitchInput.hx`.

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

If every controller disconnects while a song is playing, the game opens the pause menu (`pauseOnDisconnect`).

## Existing saves

On first launch the note binds are replaced with the Switch defaults only when they still match the stock desktop defaults. Custom rebinds are kept. The reset button in the controls menu restores the Switch defaults.

## switch_config.json

The file is created next to the other Switch data and upgraded in place to `configVersion` 3.

| Key | Default | Meaning |
| --- | --- | --- |
| `swapFaceButtons` | `false` | Swap A/B and X/Y at query time. Enable it if a build reports positional face buttons instead of the labels printed on the controller. |
| `stickAsDpad` | `true` | Left Stick also navigates menus. |
| `stickDeadzone` | `0.3` | Analog dead zone applied to connected controllers (0.05 to 0.9). |
| `menuRepeat` | `true` | Repeat held menu directions. |
| `menuRepeatDelay` | `0.4` | Seconds before the first repeat (0.1 to 1.5). |
| `menuRepeatRate` | `0.09` | Seconds between repeats (0.03 to 0.5). |
| `mirrorMobileCodes` | `true` | Mirror pad input into `MobileControls` flags on states listed in `SwitchInput.mirrorStates`. |
| `pauseOnDisconnect` | `true` | Pause gameplay when all controllers disconnect. |

## Button prompts

`SwitchPrompts.press('accept', 'TO CONTINUE')` returns `PRESS A TO CONTINUE` on the Switch and falls back to the keyboard name elsewhere. `InputFormatter.getGamepadName` returns Switch names (A, B, X, Y, L, R, ZL, ZR, +, -) in Switch builds.
