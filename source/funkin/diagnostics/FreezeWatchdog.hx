package diagnostics;

import flixel.FlxG;
import haxe.Timer;
#if (sys && cpp && !SWITCH_BUILD && !PS4_BUILD)
import sys.thread.Thread;
#end

class FreezeWatchdog
{
	static inline var LIMIT_SECONDS:Float = 10;
	static inline var CHECK_SECONDS:Float = 0.5;

	public static var running(default, null):Bool = false;

	static var beat:Float = 0;
	static var paused:Bool = false;
	static var reported:Bool = false;
	static var stopped:Bool = false;

	public static function start():Void
	{
		#if (sys && cpp && !SWITCH_BUILD && !PS4_BUILD)
		if (running) return;

		running = true;
		stopped = false;
		beat = Timer.stamp();

		FlxG.signals.postUpdate.add(pulse);
		FlxG.signals.focusLost.add(onFocusLost);
		FlxG.signals.focusGained.add(onFocusGained);

		Thread.create(watch);
		#end
	}

	public static function stop():Void
	{
		stopped = true;
		running = false;
	}

	#if (sys && cpp && !SWITCH_BUILD && !PS4_BUILD)
	static function pulse():Void
	{
		if (reported)
		{
			Breadcrumbs.add('freeze', 'recovered after ' + Math.round(Timer.stamp() - beat) + ' s');
			reported = false;
		}

		beat = Timer.stamp();
	}

	static function onFocusLost():Void
	{
		paused = true;
	}

	static function onFocusGained():Void
	{
		beat = Timer.stamp();
		paused = false;
	}

	static function watch():Void
	{
		while (!stopped)
		{
			Sys.sleep(CHECK_SECONDS);

			if (paused || reported) continue;

			var gap:Float = Timer.stamp() - beat;

			if (gap >= LIMIT_SECONDS)
			{
				reported = true;

				try
				{
					SonicFreezeReport.write(gap);
				}
				catch (e:Dynamic) {}
			}
		}
	}
	#end
}
