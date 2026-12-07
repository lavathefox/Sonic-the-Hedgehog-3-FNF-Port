package debug.tools;

import flixel.FlxG;

class FramerateCap
{
	public static final PRESETS:Array<Int> = [30, 60, 75, 90, 120, 144, 165, 240];

	public static var index(default, null):Int = -1;

	static var original:Int = 0;

	public static function cycle(step:Int = 1):String
	{
		capture();

		final total:Int = PRESETS.length + 1;
		final slot:Int = (((index + 1 + step) % total) + total) % total;

		index = slot - 1;
		apply(index < 0 ? original : PRESETS[index]);

		return label();
	}

	public static function restore():String
	{
		capture();

		index = -1;
		apply(original);

		return label();
	}

	public static function label():String
	{
		capture();

		final fps:Int = FlxG.drawFramerate;

		return index < 0 ? 'Default (' + fps + ')' : 'Cap ' + fps;
	}

	static function capture():Void
	{
		if (original <= 0)
			original = FlxG.drawFramerate;
	}

	static function apply(value:Int):Void
	{
		if (value <= 0)
			return;

		if (value > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = value;
			FlxG.drawFramerate = value;
		}
		else
		{
			FlxG.drawFramerate = value;
			FlxG.updateFramerate = value;
		}
	}
}
