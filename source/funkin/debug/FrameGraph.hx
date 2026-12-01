package debug;

import openfl.display.Sprite;

class FrameGraph extends Sprite
{
	public var graphWidth(default, null):Int;
	public var graphHeight(default, null):Int;

	public var backgroundAlpha:Float = 0.45;

	static inline var GOOD:Int = 0x55FF88;
	static inline var WARN:Int = 0xFFD84D;
	static inline var BAD:Int = 0xFF4D4D;

	final samples:Array<Float> = [];

	public function new(width:Int = 180, height:Int = 36)
	{
		super();

		graphWidth = width;
		graphHeight = height;

		mouseEnabled = false;
		mouseChildren = false;
	}

	public function redraw(stats:FrameStats, targetMs:Float):Void
	{
		final count:Int = stats.copyInto(samples);

		graphics.clear();
		graphics.beginFill(0x000000, backgroundAlpha);
		graphics.drawRect(0, 0, graphWidth, graphHeight);
		graphics.endFill();

		if (count == 0 || targetMs <= 0)
			return;

		final rangeMs:Float = targetMs * 3;
		final shown:Int = count < graphWidth ? count : graphWidth;
		final firstSample:Int = count - shown;
		final barWidth:Float = graphWidth / Math.max(shown, 1);

		drawBars(firstSample, shown, barWidth, rangeMs, targetMs, 0, targetMs * 1.1, GOOD);
		drawBars(firstSample, shown, barWidth, rangeMs, targetMs, targetMs * 1.1, targetMs * 2, WARN);
		drawBars(firstSample, shown, barWidth, rangeMs, targetMs, targetMs * 2, Math.POSITIVE_INFINITY, BAD);

		drawGuide(targetMs, rangeMs);
		drawGuide(targetMs * 2, rangeMs);
	}

	function drawBars(first:Int, shown:Int, barWidth:Float, rangeMs:Float, targetMs:Float, minMs:Float, maxMs:Float, color:Int):Void
	{
		graphics.beginFill(color, 0.9);

		for (i in 0...shown)
		{
			final ms:Float = samples[first + i];

			if (ms < minMs || ms >= maxMs)
				continue;

			final normalized:Float = ms >= rangeMs ? 1 : ms / rangeMs;
			final barHeight:Float = Math.max(1, normalized * graphHeight);

			graphics.drawRect(i * barWidth, graphHeight - barHeight, Math.max(1, barWidth - 0.5), barHeight);
		}

		graphics.endFill();
	}

	function drawGuide(ms:Float, rangeMs:Float):Void
	{
		final y:Float = graphHeight - (ms / rangeMs) * graphHeight;

		if (y < 0 || y > graphHeight)
			return;

		graphics.beginFill(0xFFFFFF, 0.35);
		graphics.drawRect(0, y, graphWidth, 1);
		graphics.endFill();
	}
}
