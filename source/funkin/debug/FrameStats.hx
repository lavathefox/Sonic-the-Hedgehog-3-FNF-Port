package debug;

class FrameStats
{
	public final capacity:Int;

	public var hitchThresholdMs:Float = 33.4;

	public var count(default, null):Int = 0;
	public var totalFrames(default, null):Float = 0;
	public var totalHitches(default, null):Int = 0;

	public var lastMs(default, null):Float = 0;
	public var avgMs(default, null):Float = 0;
	public var minMs(default, null):Float = 0;
	public var maxMs(default, null):Float = 0;
	public var jitterMs(default, null):Float = 0;
	public var low1Ms(default, null):Float = 0;
	public var low01Ms(default, null):Float = 0;
	public var hitches(default, null):Int = 0;

	public var avgFps(get, never):Float;
	public var low1Fps(get, never):Float;
	public var low01Fps(get, never):Float;

	final samples:Array<Float>;
	final scratch:Array<Float>;
	var cursor:Int = 0;

	public function new(capacity:Int = 240)
	{
		this.capacity = capacity < 8 ? 8 : capacity;
		samples = [for (i in 0...this.capacity) 0.0];
		scratch = [];
	}

	public inline function push(ms:Float):Void
	{
		samples[cursor] = ms;
		cursor = (cursor + 1) % capacity;

		if (count < capacity)
			count++;

		lastMs = ms;
		totalFrames++;

		if (ms > hitchThresholdMs)
			totalHitches++;
	}

	public function reset():Void
	{
		cursor = 0;
		count = 0;
		totalFrames = 0;
		totalHitches = 0;
		lastMs = avgMs = minMs = maxMs = jitterMs = low1Ms = low01Ms = 0;
		hitches = 0;
	}

	public function averageOfLast(n:Int):Float
	{
		if (count == 0)
			return 0;

		if (n > count)
			n = count;

		if (n <= 0)
			return 0;

		var sum:Float = 0;
		var index:Int = cursor;

		for (i in 0...n)
		{
			index = index == 0 ? capacity - 1 : index - 1;
			sum += samples[index];
		}

		return sum / n;
	}

	public function refresh():Void
	{
		if (count == 0)
			return;

		var sum:Float = 0;
		var lo:Float = Math.POSITIVE_INFINITY;
		var hi:Float = 0;
		var hitchCount:Int = 0;

		scratch.resize(count);

		var start:Int = count < capacity ? 0 : cursor;

		for (i in 0...count)
		{
			var value:Float = samples[(start + i) % capacity];

			scratch[i] = value;
			sum += value;

			if (value < lo)
				lo = value;

			if (value > hi)
				hi = value;

			if (value > hitchThresholdMs)
				hitchCount++;
		}

		var mean:Float = sum / count;
		var variance:Float = 0;

		for (i in 0...count)
		{
			var diff:Float = scratch[i] - mean;
			variance += diff * diff;
		}

		avgMs = mean;
		minMs = lo;
		maxMs = hi;
		jitterMs = Math.sqrt(variance / count);
		hitches = hitchCount;

		scratch.sort(descending);

		low1Ms = averageOfWorst(Math.ceil(count * 0.01));
		low01Ms = averageOfWorst(Math.ceil(count * 0.001));
	}

	public function copyInto(out:Array<Float>):Int
	{
		var start:Int = count < capacity ? 0 : cursor;

		out.resize(count);

		for (i in 0...count)
			out[i] = samples[(start + i) % capacity];

		return count;
	}

	function averageOfWorst(n:Int):Float
	{
		if (n < 1)
			n = 1;

		if (n > scratch.length)
			n = scratch.length;

		if (n == 0)
			return 0;

		var sum:Float = 0;

		for (i in 0...n)
			sum += scratch[i];

		return sum / n;
	}

	static function descending(a:Float, b:Float):Int
	{
		return a < b ? 1 : (a > b ? -1 : 0);
	}

	inline function get_avgFps():Float
	{
		return avgMs > 0 ? 1000 / avgMs : 0;
	}

	inline function get_low1Fps():Float
	{
		return low1Ms > 0 ? 1000 / low1Ms : 0;
	}

	inline function get_low01Fps():Float
	{
		return low01Ms > 0 ? 1000 / low01Ms : 0;
	}
}
