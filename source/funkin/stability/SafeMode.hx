package stability;

import backend.CoolUtil;
import backend.Optimizer;
import diagnostics.Breadcrumbs;
import flixel.FlxG;
import flixel.util.FlxSave;
import lime.app.Application;

class SafeMode
{
	public static var active(default, null):Bool = false;

	static inline var STORE_NAME:String = 'safemode_v1';
	static inline var STRIKES_TO_ENGAGE:Int = 3;
	static inline var CLEAN_RUNS_TO_EXIT:Int = 2;
	static inline var BOOT_SECONDS:Float = 20;
	static inline var HEALTHY_SECONDS:Float = 300;
	static inline var SAFE_OPTIMIZER_MODE:String = 'EXTREME';

	static var store:FlxSave;
	static var uptime:Float = 0;
	static var began:Bool = false;
	static var counted:Bool = false;

	public static function begin():Void
	{
		if (began || !bind()) return;
		began = true;

		var strikes:Int = readInt('strikes');

		if (store.data.launching == true)
			strikes++;

		store.data.strikes = strikes;
		store.data.launching = true;

		if (strikes >= STRIKES_TO_ENGAGE && store.data.engaged != true)
		{
			store.data.engaged = true;
			store.data.cleanRuns = 0;
			store.data.previousMode = Optimizer.mode;
		}

		active = store.data.engaged == true;
		flush();

		if (active)
		{
			Optimizer.setMode(SAFE_OPTIMIZER_MODE);
			Breadcrumbs.add('safemode', 'engaged after ' + strikes + ' failed launches');
			trace('SafeMode: engaged after ' + strikes + ' failed launches');
		}

		FlxG.signals.postUpdate.add(tick);

		if (Application.current != null)
			Application.current.onExit.add(onExit);
	}

	public static function reportCrash():Void
	{
		if (!bind()) return;

		store.data.strikes = readInt('strikes') + 1;
		store.data.launching = false;
		flush();
	}

	public static function leave():Void
	{
		if (!bind()) return;

		var previous:Dynamic = store.data.previousMode;

		store.data.engaged = false;
		store.data.cleanRuns = 0;
		store.data.strikes = 0;
		active = false;
		flush();

		if (previous != null)
			Optimizer.setMode(Std.string(previous));

		Breadcrumbs.add('safemode', 'released');
	}

	static function tick():Void
	{
		uptime += FlxG.elapsed;

		if (uptime >= BOOT_SECONDS && store.data.launching == true)
		{
			store.data.launching = false;
			flush();
		}

		if (uptime >= HEALTHY_SECONDS)
		{
			FlxG.signals.postUpdate.remove(tick);
			markHealthy();
		}
	}

	static function onExit(code:Int):Void
	{
		if (store == null) return;

		if (uptime >= BOOT_SECONDS)
			markHealthy();
		else
		{
			store.data.launching = false;
			flush();
		}
	}

	static function markHealthy():Void
	{
		if (counted) return;
		counted = true;

		store.data.strikes = 0;
		store.data.launching = false;

		var release:Bool = false;

		if (store.data.engaged == true)
		{
			var runs:Int = readInt('cleanRuns') + 1;
			store.data.cleanRuns = runs;
			release = runs >= CLEAN_RUNS_TO_EXIT;
		}

		flush();

		if (release)
			leave();
	}

	static function bind():Bool
	{
		if (store != null) return true;

		try
		{
			var created:FlxSave = new FlxSave();

			if (!created.bind(STORE_NAME, CoolUtil.getSavePath()))
				return false;

			store = created;
			return true;
		}
		catch (e:Dynamic) {}

		return false;
	}

	static function flush():Void
	{
		try
		{
			store.flush();
		}
		catch (e:Dynamic) {}
	}

	static function readInt(key:String):Int
	{
		var value:Dynamic = Reflect.field(store.data, key);
		return value == null ? 0 : Std.int(value);
	}
}
