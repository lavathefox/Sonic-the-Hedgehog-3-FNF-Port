package backend.genesis.video;

import backend.genesis.GenesisSpecs;

typedef SpriteBox =
{
	var x:Int;
	var y:Int;
	var w:Int;
	var h:Int;
}

typedef LimitReport =
{
	var maxPerLine:Int;
	var tooManyTotal:Bool;
	var overflowLines:Array<Int>;
	var pixelOverflowLines:Array<Int>;
	var droppedSprites:Array<Int>;
}

/**
 * Simula os limites de sprites do VDP: 80 por quadro e 20 por linha (H40),
 * ou 64 e 16 (H32), alem do limite de pixels por linha.
 */
class SpriteLimiter
{
	public static function analyze(sprites:Array<SpriteBox>, h40:Bool = true, screenHeight:Int = 224):LimitReport
	{
		var maxLine:Int = h40 ? GenesisSpecs.SPRITES_PER_LINE_H40 : GenesisSpecs.SPRITES_PER_LINE_H32;
		var maxPixels:Int = h40 ? GenesisSpecs.SPRITE_PIXELS_PER_LINE_H40 : GenesisSpecs.SPRITE_PIXELS_PER_LINE_H32;
		var maxTotal:Int = h40 ? GenesisSpecs.SPRITES_PER_FRAME_H40 : GenesisSpecs.SPRITES_PER_FRAME_H32;

		var count:Int = sprites.length > maxTotal ? maxTotal : sprites.length;
		var overflow:Array<Int> = [];
		var pixelOverflow:Array<Int> = [];
		var dropped:Map<Int, Bool> = new Map();
		var highest:Int = 0;

		for (line in 0...screenHeight)
		{
			var n:Int = 0;
			var px:Int = 0;
			var over:Bool = false;
			var pxOver:Bool = false;

			for (i in 0...count)
			{
				var s:SpriteBox = sprites[i];
				if (line < s.y || line >= s.y + s.h) continue;

				if (n >= maxLine)
				{
					over = true;
					dropped.set(i, true);
					continue;
				}

				n++;
				px += s.w;
				if (px > maxPixels)
				{
					pxOver = true;
					dropped.set(i, true);
				}
			}

			if (n > highest) highest = n;
			if (over) overflow.push(line);
			if (pxOver) pixelOverflow.push(line);
		}

		return {
			maxPerLine: highest,
			tooManyTotal: sprites.length > maxTotal,
			overflowLines: overflow,
			pixelOverflowLines: pixelOverflow,
			droppedSprites: [for (k in dropped.keys()) k]
		};
	}
}
