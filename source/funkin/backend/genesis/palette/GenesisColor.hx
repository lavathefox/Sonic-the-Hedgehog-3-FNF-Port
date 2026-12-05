package backend.genesis.palette;

/**
 * Cores de 9 bits (3 bits por canal) do VDP e os niveis reais do DAC
 * nos modos normal, shadow e highlight.
 */
class GenesisColor
{
	public static inline var MODE_NORMAL:Int = 0;
	public static inline var MODE_SHADOW:Int = 1;
	public static inline var MODE_HIGHLIGHT:Int = 2;

	public static final LEVELS_NORMAL:Array<Int> = [0, 52, 87, 116, 144, 172, 206, 255];
	public static final LEVELS_SHADOW:Array<Int> = [0, 29, 52, 70, 87, 101, 116, 130];
	public static final LEVELS_HIGHLIGHT:Array<Int> = [130, 144, 158, 172, 187, 206, 228, 255];

	public static function levelsFor(mode:Int):Array<Int>
	{
		if (mode == MODE_SHADOW) return LEVELS_SHADOW;
		if (mode == MODE_HIGHLIGHT) return LEVELS_HIGHLIGHT;
		return LEVELS_NORMAL;
	}

	/** Indice (0-7) do nivel de hardware mais proximo de um canal de 8 bits. */
	public static function nearestIndex(value:Int, levels:Array<Int>):Int
	{
		var best:Int = 0;
		var bestDiff:Int = 1000;
		for (i in 0...levels.length)
		{
			var diff:Int = Std.int(Math.abs(levels[i] - value));
			if (diff < bestDiff)
			{
				bestDiff = diff;
				best = i;
			}
		}
		return best;
	}

	/** Monta a palavra de CRAM (----BBB-GGG-RRR-) a partir de canais de 3 bits. */
	public static inline function toCram(r3:Int, g3:Int, b3:Int):Int
		return ((b3 & 7) << 9) | ((g3 & 7) << 5) | ((r3 & 7) << 1);

	/** ARGB de 32 bits -> palavra de CRAM. */
	public static function fromArgb(argb:Int):Int
	{
		var r:Int = nearestIndex((argb >> 16) & 0xFF, LEVELS_NORMAL);
		var g:Int = nearestIndex((argb >> 8) & 0xFF, LEVELS_NORMAL);
		var b:Int = nearestIndex(argb & 0xFF, LEVELS_NORMAL);
		return toCram(r, g, b);
	}

	/** Palavra de CRAM -> ARGB opaco, no modo pedido. */
	public static function toArgb(cram:Int, mode:Int = MODE_NORMAL):Int
	{
		var levels:Array<Int> = levelsFor(mode);
		var r:Int = levels[(cram >> 1) & 7];
		var g:Int = levels[(cram >> 5) & 7];
		var b:Int = levels[(cram >> 9) & 7];
		return (0xFF << 24) | (r << 16) | (g << 8) | b;
	}

	/** Reduz um ARGB para a cor que o Mega Drive realmente mostraria. Mantem o alpha. */
	public static function quantize(argb:Int, mode:Int = MODE_NORMAL):Int
	{
		var alpha:Int = (argb >> 24) & 0xFF;
		var rgb:Int = toArgb(fromArgb(argb), mode) & 0xFFFFFF;
		return (alpha << 24) | rgb;
	}
}
