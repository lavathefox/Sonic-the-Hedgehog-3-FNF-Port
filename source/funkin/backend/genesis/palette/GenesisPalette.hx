package backend.genesis.palette;

import backend.genesis.GenesisSpecs;

import haxe.io.Bytes;

/**
 * Modelo da CRAM: 4 linhas x 16 cores. Indice 0 de cada linha e transparente.
 */
class GenesisPalette
{
	public var words:Array<Int>;

	public function new()
	{
		words = [for (i in 0...GenesisSpecs.CRAM_COLORS) 0];
	}

	inline function slot(line:Int, index:Int):Int
		return (line & 3) * GenesisSpecs.COLORS_PER_LINE + (index & 15);

	public function setWord(line:Int, index:Int, word:Int):Void
		words[slot(line, index)] = word & 0x0EEE;

	public function getWord(line:Int, index:Int):Int
		return words[slot(line, index)];

	public function setArgb(line:Int, index:Int, argb:Int):Void
		setWord(line, index, GenesisColor.fromArgb(argb));

	/** ARGB final da cor. Indice 0 devolve 0 (transparente). */
	public function getArgb(line:Int, index:Int, mode:Int = 0):Int
	{
		if ((index & 15) == 0) return 0;
		return GenesisColor.toArgb(getWord(line, index), mode);
	}

	/** Indice (1-15) da cor da linha mais proxima de um ARGB. */
	public function nearestIndex(line:Int, argb:Int):Int
	{
		var target:Int = GenesisColor.quantize(argb);
		var best:Int = 1;
		var bestDist:Int = 0x7FFFFFFF;
		for (i in 1...GenesisSpecs.COLORS_PER_LINE)
		{
			var c:Int = getArgb(line, i);
			var dr:Int = ((c >> 16) & 0xFF) - ((target >> 16) & 0xFF);
			var dg:Int = ((c >> 8) & 0xFF) - ((target >> 8) & 0xFF);
			var db:Int = (c & 0xFF) - (target & 0xFF);
			var dist:Int = dr * dr + dg * dg + db * db;
			if (dist < bestDist)
			{
				bestDist = dist;
				best = i;
			}
		}
		return best;
	}

	/**
	 * Preenche uma linha com as 15 cores mais frequentes (ja em 9 bits) de uma lista de pixels ARGB.
	 * Devolve quantas cores distintas existiam (maior que 15 = a imagem nao cabe numa linha).
	 */
	public function fitLine(line:Int, pixels:Array<Int>):Int
	{
		var counts:Map<Int, Int> = new Map();
		for (p in pixels)
		{
			if (((p >> 24) & 0xFF) < 128) continue;
			var w:Int = GenesisColor.fromArgb(p);
			counts.set(w, counts.exists(w) ? counts.get(w) + 1 : 1);
		}

		var keys:Array<Int> = [for (k in counts.keys()) k];
		keys.sort(function(a:Int, b:Int):Int return counts.get(b) - counts.get(a));

		setWord(line, 0, 0);
		for (i in 1...GenesisSpecs.COLORS_PER_LINE)
			setWord(line, i, i - 1 < keys.length ? keys[i - 1] : 0);

		return keys.length;
	}

	/** Le 128 bytes de CRAM (big-endian). */
	public function loadFromBytes(data:Bytes, offset:Int = 0):Void
	{
		for (i in 0...GenesisSpecs.CRAM_COLORS)
		{
			var pos:Int = offset + i * 2;
			if (pos + 1 >= data.length) break;
			words[i] = ((data.get(pos) << 8) | data.get(pos + 1)) & 0x0EEE;
		}
	}

	public function toBytes():Bytes
	{
		var out:Bytes = Bytes.alloc(GenesisSpecs.CRAM_SIZE);
		for (i in 0...GenesisSpecs.CRAM_COLORS)
		{
			out.set(i * 2, (words[i] >> 8) & 0xFF);
			out.set(i * 2 + 1, words[i] & 0xFF);
		}
		return out;
	}
}
