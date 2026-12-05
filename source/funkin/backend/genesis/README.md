# backend/genesis

Small helper classes based on how the Sega Mega Drive / Genesis hardware works. It's not an emulator and nothing in the game uses these yet, you just call them where you need them.

Everything here is standalone except `GenesisPad`, which reads keys through `FlxG.keys`.

## What's in here

- `GenesisSpecs` - clock speeds, resolutions, memory sizes, sprite limits, audio channels
- `palette/GenesisColor` - 9-bit color and the real DAC levels (normal, shadow, highlight)
- `palette/GenesisPalette` - CRAM with 4 lines of 16 colors, plus fitting an image to a palette line
- `video/VDPTiming` - scanlines, frame length, VBlank
- `video/FramePacer` - fixed timestep at ~59.92 Hz (NTSC) or ~49.70 Hz (PAL)
- `video/SpriteLimiter` - checks sprites against the per-frame and per-line limits
- `region/GenesisRegion` - NTSC-J, NTSC-U, PAL and the version register
- `rom/GenesisRomHeader` - reads the ROM header and checks the checksum
- `memory/GenesisMemoryMap` - 68000 address map
- `input/GenesisPad` - 3 and 6 button pad

## Install

Put the folder in `source/funkin/backend/genesis/`. The package is `backend.genesis`, so it has to be there or the imports won't resolve.

## Known gaps

- `.smd` ROMs are detected but not deinterleaved
- The region field parser guesses between the old letter format (J/U/E) and the hex bitmask, so a lone `E` is read as Europe
