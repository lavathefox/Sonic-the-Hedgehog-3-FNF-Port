package debug;

import haxe.Timer;
import lime.system.Clipboard;

class FrameRecorder
{
	public static var maxFrames:Int = 72000;

	public static var recording(default, null):Bool = false;
	public static var count(get, never):Int;

	static final times:Array<Float> = [];

	static var startedAt:Float = 0;

	public static function start():Void
	{
		times.resize(0);
		startedAt = Timer.stamp();
		recording = true;
	}

	public static function push(ms:Float):Void
	{
		if (recording && times.length < maxFrames)
			times.push(ms);
	}

	public static function stop():String
	{
		recording = false;

		if (times.length == 0)
			return 'empty';

		final text:String = csv();
		final path:Null<String> = DebugReport.writeFile('frames', text, 'csv');

		if (path != null)
			return 'saved ' + times.length + ' frames';

		try
		{
			Clipboard.text = text;
			return 'copied ' + times.length + ' frames';
		}
		catch (e:Dynamic) {}

		return 'could not save ' + times.length + ' frames';
	}

	public static function elapsed():Float
	{
		return recording ? Timer.stamp() - startedAt : 0;
	}

	public static function summary():String
	{
		if (times.length == 0)
			return 'no frames';

		var sum:Float = 0;
		var worst:Float = 0;

		for (value in times)
		{
			sum += value;

			if (value > worst)
				worst = value;
		}

		final mean:Float = sum / times.length;

		return times.length + ' frames • avg ' + MemoryMonitor.round(mean, 2) + ' ms • worst ' + MemoryMonitor.round(worst, 1) + ' ms';
	}

	public static function csv():String
	{
		final out:StringBuf = new StringBuf();
		var clock:Float = 0;

		out.add('frame,ms,fps,time_s\n');

		for (i in 0...times.length)
		{
			final ms:Float = times[i];

			clock += ms;
			out.add((i + 1) + ',' + MemoryMonitor.round(ms, 3) + ',' + MemoryMonitor.round(ms > 0 ? 1000 / ms : 0, 2) + ',' + MemoryMonitor.round(clock / 1000, 4) + '\n');
		}

		return out.toString();
	}

	static function get_count():Int
	{
		return times.length;
	}
}
