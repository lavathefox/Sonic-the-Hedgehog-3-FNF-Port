package backend.genesis;

class GenesisSpecs
{
	public static inline var MASTER_CLOCK_NTSC:Float = 53693175.0;
	public static inline var MASTER_CLOCK_PAL:Float = 53203424.0;
	public static inline var M68K_DIVIDER:Int = 7;
	public static inline var Z80_DIVIDER:Int = 15;
	public static inline var YM2612_DIVIDER:Int = 1008;
	public static inline var PSG_DIVIDER:Int = 15;

	public static inline var MASTER_CYCLES_PER_LINE:Int = 3420;
	public static inline var LINES_NTSC:Int = 262;
	public static inline var LINES_PAL:Int = 313;

	public static inline var WIDTH_H40:Int = 320;
	public static inline var WIDTH_H32:Int = 256;
	public static inline var HEIGHT_V28:Int = 224;
	public static inline var HEIGHT_V30:Int = 240;

	public static inline var TILE_SIZE:Int = 8;
	public static inline var TILE_BYTES:Int = 32;
	public static inline var PALETTE_LINES:Int = 4;
	public static inline var COLORS_PER_LINE:Int = 16;
	public static inline var CRAM_COLORS:Int = 64;
	public static inline var TOTAL_COLORS:Int = 512;

	public static inline var VRAM_SIZE:Int = 0x10000;
	public static inline var CRAM_SIZE:Int = 128;
	public static inline var VSRAM_SIZE:Int = 80;
	public static inline var WORK_RAM_SIZE:Int = 0x10000;
	public static inline var Z80_RAM_SIZE:Int = 0x2000;

	public static inline var SPRITES_PER_FRAME_H40:Int = 80;
	public static inline var SPRITES_PER_FRAME_H32:Int = 64;
	public static inline var SPRITES_PER_LINE_H40:Int = 20;
	public static inline var SPRITES_PER_LINE_H32:Int = 16;
	public static inline var SPRITE_PIXELS_PER_LINE_H40:Int = 320;
	public static inline var SPRITE_PIXELS_PER_LINE_H32:Int = 256;

	public static inline var FM_CHANNELS:Int = 6;
	public static inline var PSG_TONE_CHANNELS:Int = 3;
	public static inline var PSG_NOISE_CHANNELS:Int = 1;

	public static inline function masterClock(pal:Bool):Float
		return pal ? MASTER_CLOCK_PAL : MASTER_CLOCK_NTSC;

	public static inline function m68kClock(pal:Bool):Float
		return masterClock(pal) / M68K_DIVIDER;

	public static inline function z80Clock(pal:Bool):Float
		return masterClock(pal) / Z80_DIVIDER;

	public static inline function psgClock(pal:Bool):Float
		return masterClock(pal) / PSG_DIVIDER;

	public static inline function ym2612SampleRate(pal:Bool):Float
		return masterClock(pal) / YM2612_DIVIDER;

	public static inline function totalLines(pal:Bool):Int
		return pal ? LINES_PAL : LINES_NTSC;

	public static inline function refreshRate(pal:Bool):Float
		return masterClock(pal) / (MASTER_CYCLES_PER_LINE * totalLines(pal));
}
