package api;

import save.Save;

class StatsAPI
{
	static inline var KEY:String = "sonic3_stats";
	static inline var PLAYTIME:String = "playtimeSeconds";

	public static var loaded(default, null):Bool = false;
	public static var lastError(default, null):String = "";

	static var counters:Map<String, Float> = new Map();

	public static function load():Bool
	{
		counters.clear();
		try
		{
			var stored:Dynamic = Save.get(KEY);
			if (stored != null)
			{
				for (field in Reflect.fields(stored))
				{
					var value:Dynamic = Reflect.field(stored, field);
					if (validKey(field) && Std.isOfType(value, Float))
						counters.set(field, value);
				}
			}
		}
		catch (e:Dynamic)
		{
			lastError = Std.string(e);
			return false;
		}

		loaded = true;
		lastError = "";
		return true;
	}

	public static function save():Bool
	{
		if (!loaded)
		{
			lastError = "Stats are not loaded";
			return false;
		}

		Save.set(KEY, snapshot());
		var ok:Bool = Save.save();
		lastError = ok ? "" : Save.lastError;
		return ok;
	}

	public static function update(elapsed:Float):Void
	{
		if (loaded)
			increment(PLAYTIME, elapsed);
	}

	public static function increment(key:String, amount:Float = 1):Float
	{
		if (!validKey(key))
			return 0;
		var value:Float = get(key) + amount;
		counters.set(key, value);
		return value;
	}

	public static function set(key:String, value:Float):Bool
	{
		if (!validKey(key))
			return false;
		counters.set(key, value);
		return true;
	}

	public static function setMax(key:String, value:Float):Bool
	{
		if (!validKey(key))
			return false;
		if (!counters.exists(key) || value > counters.get(key))
			counters.set(key, value);
		return true;
	}

	public static function get(key:String, fallback:Float = 0):Float
	{
		return validKey(key) && counters.exists(key) ? counters.get(key) : fallback;
	}

	public static function reset():Void
	{
		counters.clear();
	}

	public static function snapshot():Dynamic
	{
		var result:Dynamic = {};
		for (key in counters.keys())
			Reflect.setField(result, key, counters.get(key));
		return result;
	}

	static inline function validKey(key:String):Bool
	{
		return key != null && key.length > 0 && key.length <= 128 && key != "__proto__";
	}
}
