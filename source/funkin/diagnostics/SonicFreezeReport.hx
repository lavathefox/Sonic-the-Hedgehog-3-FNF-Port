package diagnostics;

import haxe.Timer;

class SonicFreezeReport
{
	public static var count(default, null):Int = 0;
	public static var lastPath(default, null):Null<String> = null;

	public static function build(gapSeconds:Float):String
	{
		var age:Float = SonicSnapshot.age();
		var out:StringBuf = new StringBuf();

		out.add(SonicReport.header('freeze', 'main thread stalled for ' + Math.round(gapSeconds) + ' s in ' + Breadcrumbs.lastState));
		out.add(SonicReport.section('Likely cause', diagnose(gapSeconds)));
		out.add(SonicReport.section('Last snapshot (' + (age >= 0 ? Math.round(age) + ' s' : '?') + ' before this report)', SonicSnapshot.latest()));
		out.add(SonicReport.section('Breadcrumbs', Breadcrumbs.dump()));

		return out.toString();
	}

	public static function write(gapSeconds:Float):Null<String>
	{
		count++;
		lastPath = SonicReport.save('freeze', build(gapSeconds));
		return lastPath;
	}

	static function diagnose(gapSeconds:Float):String
	{
		var started:Float = Timer.stamp() - gapSeconds;

		if (Breadcrumbs.lastStateStamp > 0 && Math.abs(Breadcrumbs.lastStateStamp - started) <= 3)
			return 'stall began right after switching to ' + Breadcrumbs.lastState + ': heavy create(), asset loading or a blocking script';

		if (Breadcrumbs.lastTag == 'error' && Breadcrumbs.lastStamp >= started - 3)
			return 'stall followed a caught error: ' + Breadcrumbs.lastMessage;

		return 'no recent trigger: look for an infinite loop in Lua/HScript, blocking file I/O or a driver stall';
	}
}
