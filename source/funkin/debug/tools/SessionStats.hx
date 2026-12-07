package debug.tools;

import debug.FPSCounter;
import debug.MemoryMonitor;
import flixel.FlxG;
import haxe.Timer;

typedef StateVisit =
{
	var name:String;
	var enteredAt:Float;
}

class SessionStats
{
	public static var historyLimit:Int = 16;
	public static var warmupSeconds:Float = 3;

	public static var stateSwitches(default, null):Int = 0;
	public static var peakFps(default, null):Int = 0;
	public static var lowestFps(default, null):Int = 0;
	public static var samples(default, null):Int = 0;

	static final history:Array<StateVisit> = [];

	static var startedAt:Float = Timer.stamp();
	static var fpsSum:Float = 0;
	static var attached:Bool = false;

	public static function attach():Void
	{
		if (attached || FlxG.signals == null)
			return;

		attached = true;
		FlxG.signals.postStateSwitch.add(onStateSwitch);
		onStateSwitch();
		stateSwitches = 0;
	}

	public static function detach():Void
	{
		if (!attached || FlxG.signals == null)
			return;

		attached = false;
		FlxG.signals.postStateSwitch.remove(onStateSwitch);
	}

	public static function record(fps:Int):Void
	{
		if (fps <= 0 || uptime() < warmupSeconds)
			return;

		samples++;
		fpsSum += fps;

		if (fps > peakFps)
			peakFps = fps;

		if (lowestFps == 0 || fps < lowestFps)
			lowestFps = fps;
	}

	public static function reset():Void
	{
		startedAt = Timer.stamp();
		stateSwitches = 0;
		peakFps = 0;
		lowestFps = 0;
		samples = 0;
		fpsSum = 0;
		history.resize(0);
		onStateSwitch();
		stateSwitches = 0;
	}

	public static inline function uptime():Float
	{
		return Timer.stamp() - startedAt;
	}

	public static function averageFps():Float
	{
		return samples > 0 ? fpsSum / samples : 0;
	}

	public static function path(count:Int = 5):String
	{
		final start:Int = history.length > count ? history.length - count : 0;
		final names:Array<String> = [];

		for (i in start...history.length)
			names.push(history[i].name);

		return names.join(' > ');
	}

	public static function lines():Array<String>
	{
		final out:Array<String> = [];

		out.push('Session: ' + formatTime(uptime()) + ' • state switches ' + stateSwitches);
		out.push('FPS: avg ' + MemoryMonitor.round(averageFps(), 1) + ' • peak ' + peakFps + ' • lowest ' + lowestFps);

		final counter:Null<FPSCounter> = FPSCounter.instance;

		if (counter != null)
			out.push('Frames: ' + Std.int(counter.stats.totalFrames) + ' • hitches ' + counter.stats.totalHitches);

		out.push('Path: ' + path());

		return out;
	}

	public static function formatTime(seconds:Float):String
	{
		final total:Int = Std.int(seconds);
		final hours:Int = Std.int(total / 3600);
		final minutes:Int = Std.int((total % 3600) / 60);
		final secs:Int = total % 60;

		final tail:String = (minutes < 10 && hours > 0 ? '0' : '') + minutes + ':' + (secs < 10 ? '0' : '') + secs;

		return hours > 0 ? hours + ':' + tail : tail;
	}

	static function onStateSwitch():Void
	{
		stateSwitches++;

		history.push({name: currentStateName(), enteredAt: uptime()});

		while (history.length > historyLimit)
			history.shift();
	}

	static function currentStateName():String
	{
		final state = FlxG.state;

		if (state == null)
			return 'none';

		final full:String = Type.getClassName(Type.getClass(state));

		return full == null ? '?' : full.substr(full.lastIndexOf('.') + 1);
	}
}
