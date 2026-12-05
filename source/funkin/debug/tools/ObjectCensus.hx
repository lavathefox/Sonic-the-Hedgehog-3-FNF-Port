package debug.tools;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxState;
import flixel.group.FlxGroup.FlxTypedGroup;
import haxe.Timer;

typedef CensusEntry =
{
	var name:String;
	var count:Int;
}

class ObjectCensus
{
	public static var interval:Float = 2;
	public static var maxDepth:Int = 8;
	public static var maxObjects:Int = 20000;

	public static var total(default, null):Int = 0;
	public static var alive(default, null):Int = 0;
	public static var truncated(default, null):Bool = false;

	static final counts:Map<String, Int> = new Map();
	static var nextScan:Float = 0;

	public static function update(force:Bool = false):Void
	{
		final now:Float = Timer.stamp();

		if (!force && now < nextScan)
			return;

		nextScan = now + interval;
		scan();
	}

	public static function scan():Void
	{
		counts.clear();

		total = 0;
		alive = 0;
		truncated = false;

		final state:Null<FlxState> = FlxG.state;

		if (state == null)
			return;

		visit(state, 0);

		if (state.subState != null)
			visit(state.subState, 0);
	}

	public static function top(limit:Int):Array<CensusEntry>
	{
		final list:Array<CensusEntry> = [for (name => count in counts) {name: name, count: count}];

		list.sort(function(a:CensusEntry, b:CensusEntry):Int
		{
			if (a.count != b.count)
				return b.count - a.count;

			return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0);
		});

		return list.length > limit ? list.slice(0, limit) : list;
	}

	public static function summary(limit:Int = 3):String
	{
		if (total == 0)
			return 'Objects: 0';

		var line:String = 'Objects: ' + total + ' (' + alive + ' alive)';

		for (entry in top(limit))
			line += ' • ' + entry.name + ' ' + entry.count;

		if (truncated)
			line += ' • (!) truncated';

		return line;
	}

	static function visit(object:FlxBasic, depth:Int):Void
	{
		if (object == null)
			return;

		if (total >= maxObjects)
		{
			truncated = true;
			return;
		}

		total++;

		if (object.alive)
			alive++;

		final name:String = shortName(object);
		final current:Int = counts.exists(name) ? counts.get(name) : 0;

		counts.set(name, current + 1);

		if (depth >= maxDepth || !Std.isOfType(object, FlxTypedGroup))
			return;

		final group:FlxTypedGroup<FlxBasic> = cast object;

		for (member in group.members)
			visit(member, depth + 1);
	}

	static function shortName(object:Dynamic):String
	{
		final full:String = Type.getClassName(Type.getClass(object));

		return full == null ? '?' : full.substr(full.lastIndexOf('.') + 1);
	}
}
