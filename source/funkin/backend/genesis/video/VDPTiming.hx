package backend.genesis.video;

import backend.genesis.GenesisSpecs;

/** Calculos de linhas, quadros e VBlank do VDP. */
class VDPTiming
{
	public static inline function frameSeconds(pal:Bool):Float
		return 1.0 / GenesisSpecs.refreshRate(pal);

	public static inline function lineSeconds(pal:Bool):Float
		return frameSeconds(pal) / GenesisSpecs.totalLines(pal);

	public static inline function activeLines(v30:Bool):Int
		return v30 ? GenesisSpecs.HEIGHT_V30 : GenesisSpecs.HEIGHT_V28;

	/** Linha atual (0-based) dentro do quadro, dado o tempo desde o inicio dele. */
	public static function lineAt(secondsIntoFrame:Float, pal:Bool):Int
	{
		var line:Int = Std.int(secondsIntoFrame / lineSeconds(pal));
		var total:Int = GenesisSpecs.totalLines(pal);
		return line < 0 ? 0 : (line >= total ? total - 1 : line);
	}

	public static inline function isVBlank(line:Int, v30:Bool):Bool
		return line >= activeLines(v30);
}
