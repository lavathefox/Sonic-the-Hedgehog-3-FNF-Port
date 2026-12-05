package gens;

import backend.MusicBeatState;
import flixel.FlxBasic;
import flixel.FlxG;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup;

class GensRefs
{
	static inline var MAX_DEPTH:Int = 6;
	static var SUBS:Array<String> = ["scale", "offset", "scrollFactor", "velocity", "acceleration", "origin", "scroll"];

	var entries:Array<{path:String, obj:Dynamic}> = null;

	public function new() {}

	public static function variables():Map<String, Dynamic>
	{
		if (FlxG.state == null || !Std.isOfType(FlxG.state, MusicBeatState)) return null;
		var state:MusicBeatState = cast FlxG.state;
		return state.variables;
	}

	public static function members(o:Dynamic):Array<Dynamic>
	{
		if (o == null) return null;

		if (Std.isOfType(o, FlxSpriteGroup))
		{
			var sg:FlxSpriteGroup = cast o;
			return cast sg.members;
		}

		if (Std.isOfType(o, FlxTypedGroup))
		{
			var g:FlxTypedGroup<FlxBasic> = cast o;
			return cast g.members;
		}

		return null;
	}

	public static function stateFields():Array<String>
	{
		if (FlxG.state == null) return [];
		return Type.getInstanceFields(Type.getClass(FlxG.state));
	}

	public static function className(o:Dynamic):String
	{
		var cls:Class<Dynamic> = o == null ? null : Type.getClass(o);
		return cls == null ? "" : Type.getClassName(cls);
	}

	public function find(target:Dynamic):String
	{
		if (target == null) return null;
		if (entries == null) build();

		for (e in entries)
			if (e.obj == target) return e.path;

		for (e in entries)
			for (sub in SUBS)
				if (read(e.obj, sub) == target) return e.path + "|" + sub;

		return null;
	}

	public static function resolve(path:String):Dynamic
	{
		if (path == null || FlxG.state == null) return null;

		var parts = path.split("|");
		var root:String = parts[0];
		var colon = root.indexOf(":");
		var kind = colon < 0 ? root : root.substr(0, colon);
		var rest = colon < 0 ? "" : root.substr(colon + 1);
		var obj:Dynamic = null;

		switch (kind)
		{
			case "state":
				obj = FlxG.state;
			case "cam":
				obj = FlxG.cameras.list[Std.parseInt(rest)];
			case "var":
				var vars = variables();
				if (vars != null) obj = vars.get(rest);
			case "field":
				var steps = rest.split("/");
				obj = Reflect.field(FlxG.state, steps.shift());
				obj = descend(obj, steps);
			case "member":
				obj = descend(FlxG.state, rest.split("/"));
		}

		if (parts.length > 1) obj = read(obj, parts[1]);
		return obj;
	}

	static function descend(obj:Dynamic, steps:Array<String>):Dynamic
	{
		for (step in steps)
		{
			var list = members(obj);
			if (list == null) return null;
			obj = list[Std.parseInt(step)];
		}
		return obj;
	}

	static function read(o:Dynamic, name:String):Dynamic
	{
		if (o == null) return null;
		try
		{
			return Reflect.getProperty(o, name);
		}
		catch (e:Dynamic) {}
		return null;
	}

	function build():Void
	{
		entries = [];
		if (FlxG.state == null) return;

		entries.push({path: "state", obj: FlxG.state});

		for (i in 0...FlxG.cameras.list.length)
			entries.push({path: "cam:" + i, obj: FlxG.cameras.list[i]});

		var vars = variables();
		if (vars != null)
			for (key => value in vars)
				if (value != null && Std.isOfType(value, FlxBasic)) entries.push({path: "var:" + key, obj: value});

		for (name in stateFields())
		{
			var value:Dynamic = Reflect.field(FlxG.state, name);
			if (value == null || !Std.isOfType(value, FlxBasic)) continue;
			entries.push({path: "field:" + name, obj: value});
			walk(value, "field:" + name + "/", 1);
		}

		walk(FlxG.state, "member:", 0);
	}

	function walk(o:Dynamic, prefix:String, depth:Int):Void
	{
		var list = members(o);
		if (list == null || depth >= MAX_DEPTH) return;

		for (i in 0...list.length)
		{
			if (list[i] == null) continue;
			entries.push({path: prefix + i, obj: list[i]});
			walk(list[i], prefix + i + "/", depth + 1);
		}
	}
}
