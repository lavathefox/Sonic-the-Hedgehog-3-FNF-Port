package backend.genesis.video;

class FramePacer
{
	public var pal:Bool;
	public var maxCatchUp:Int = 4;
	public var accumulator:Float = 0;

	public function new(pal:Bool = false)
	{
		this.pal = pal;
	}

	public inline function frameTime():Float
		return VDPTiming.frameSeconds(pal);

	public function step(elapsed:Float):Int
	{
		accumulator += elapsed;
		var ft:Float = frameTime();
		var steps:Int = 0;
		while (accumulator >= ft && steps < maxCatchUp)
		{
			accumulator -= ft;
			steps++;
		}
		if (accumulator >= ft) accumulator = 0;
		return steps;
	}

	public inline function alpha():Float
		return accumulator / frameTime();

	public inline function reset():Void
		accumulator = 0;
}
