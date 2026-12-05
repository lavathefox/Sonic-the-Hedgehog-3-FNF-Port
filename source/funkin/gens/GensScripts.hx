package gens;

import states.PlayState;
#if LUA_ALLOWED
import psychlua.FunkinLua;
#end
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end

@:access(crowplexus.iris.Iris)
class GensScripts
{
	public static function capture():Dynamic
	{
		var lua:Array<Dynamic> = [];
		var hscripts:Array<Dynamic> = [];
		var pi = PlayState.instance;

		#if LUA_ALLOWED
		if (pi != null && flixel.FlxG.state == pi)
			for (item in luaScripts(pi))
			{
				var dump = GensLuaState.dump(item.script);
				if (dump != null) lua.push({key: item.key, data: dump});
			}
		#end

		#if HSCRIPT_ALLOWED
		if (pi != null && flixel.FlxG.state == pi)
			for (item in haxeScripts(pi))
			{
				var interp:CustomInterp = cast item.script.interp;
				var locals:Dynamic = {};
				for (name => ref in interp.scriptVars)
					put(locals, name, ref.r);
				hscripts.push({key: item.key, globals: encodeMap(interp.variables), locals: locals});
			}
		#end

		var vars = GensRefs.variables();
		return {lua: lua, hscripts: hscripts, vars: vars == null ? null : encodeMap(vars)};
	}

	public static function restore(data:Dynamic):Void
	{
		if (data == null) return;
		var pi = PlayState.instance;

		var vars = GensRefs.variables();
		if (vars != null && data.vars != null)
		{
			for (key in [for (k in vars.keys()) k])
				if (!Reflect.hasField(data.vars, key) && encode(vars.get(key), 0) != null) vars.remove(key);
			decodeMap(vars, data.vars);
		}

		#if LUA_ALLOWED
		if (pi != null && flixel.FlxG.state == pi && data.lua != null)
		{
			var saved:Array<Dynamic> = data.lua;
			for (item in luaScripts(pi))
				for (r in saved)
					if (r.key == item.key) GensLuaState.load(item.script, r.data);
		}
		#end

		#if HSCRIPT_ALLOWED
		if (pi != null && flixel.FlxG.state == pi && data.hscripts != null)
		{
			var saved:Array<Dynamic> = data.hscripts;
			for (item in haxeScripts(pi))
				for (r in saved)
				{
					if (r.key != item.key) continue;
					try
					{
						var interp:CustomInterp = cast item.script.interp;
						decodeMap(interp.variables, r.globals);
						for (name => ref in interp.scriptVars)
							if (Reflect.hasField(r.locals, name)) ref.r = decode(Reflect.field(r.locals, name), ref.r);
					}
					catch (e:Dynamic) {}
				}
		}
		#end
	}

	#if LUA_ALLOWED
	static function luaScripts(pi:PlayState):Array<{key:String, script:FunkinLua}>
	{
		var seen:Map<String, Int> = new Map();
		var out:Array<{key:String, script:FunkinLua}> = [];
		if (pi.luaArray == null) return out;

		for (script in pi.luaArray)
		{
			if (script == null || script.closed || script.lua == null) continue;
			var n:Int = seen.exists(script.scriptName) ? seen.get(script.scriptName) + 1 : 0;
			seen.set(script.scriptName, n);
			out.push({key: script.scriptName + "#" + n, script: script});
		}
		return out;
	}
	#end

	#if HSCRIPT_ALLOWED
	static function haxeScripts(pi:PlayState):Array<{key:String, script:HScript}>
	{
		var all:Array<{key:String, script:HScript}> = [];
		if (pi.hscriptArray != null)
			for (script in pi.hscriptArray)
				if (script != null) all.push({key: "hx:" + script.origin, script: script});

		#if LUA_ALLOWED
		if (pi.luaArray != null)
			for (lua in pi.luaArray)
				if (lua != null && lua.hscript != null) all.push({key: "lua:" + lua.scriptName, script: lua.hscript});
		#end

		return all.filter(function(item) return item.script.interp != null);
	}
	#end

	static function encodeMap(map:Map<String, Dynamic>):Dynamic
	{
		var out:Dynamic = {};
		for (key => value in map)
			put(out, key, value);
		return out;
	}

	static function put(out:Dynamic, key:String, value:Dynamic):Void
	{
		var encoded = encode(value, 0);
		if (encoded != null) Reflect.setField(out, key, encoded);
	}

	static function decodeMap(map:Map<String, Dynamic>, data:Dynamic):Void
	{
		if (data == null) return;
		for (key in Reflect.fields(data))
			map.set(key, decode(Reflect.field(data, key), map.get(key)));
	}

	static function encode(v:Dynamic, depth:Int):Dynamic
	{
		if (depth > 8) return null;

		switch (Type.typeof(v))
		{
			case TNull:
				return {t: "n"};
			case TBool | TInt:
				return {t: "v", v: v};
			case TFloat:
				return Math.isFinite(v) ? {t: "v", v: v} : null;
			case TObject:
				if (Std.isOfType(v, Class) || Std.isOfType(v, Enum)) return null;
				return encodeFields("o", Reflect.fields(v), function(k) return Reflect.field(v, k), depth);
			case TClass(c):
				if (c == String) return {t: "v", v: v};
				if (c == Array)
				{
					var list:Array<Dynamic> = [];
					for (item in (v : Array<Dynamic>))
					{
						var e = encode(item, depth + 1);
						if (e == null) return null;
						list.push(e);
					}
					return {t: "a", v: list};
				}
				if (Std.isOfType(v, haxe.ds.StringMap))
				{
					var map:haxe.ds.StringMap<Dynamic> = cast v;
					return encodeFields("m", [for (k in map.keys()) k], function(k) return map.get(k), depth);
				}
				return null;
			default:
				return null;
		}
	}

	static function encodeFields(kind:String, keys:Array<String>, read:String->Dynamic, depth:Int):Dynamic
	{
		var out:Dynamic = {};
		for (k in keys)
		{
			var e = encode(read(k), depth + 1);
			if (e == null) return null;
			Reflect.setField(out, k, e);
		}
		return {t: kind, v: out};
	}

	static function decode(e:Dynamic, current:Dynamic):Dynamic
	{
		switch ((e.t : String))
		{
			case "v":
				return e.v;
			case "a":
				var saved:Array<Dynamic> = e.v;
				var list:Array<Dynamic> = Std.isOfType(current, Array) ? current : [];
				var values:Array<Dynamic> = [for (i in 0...saved.length) decode(saved[i], list[i])];
				list.splice(0, list.length);
				for (value in values) list.push(value);
				return list;
			case "m":
				var map:haxe.ds.StringMap<Dynamic> = Std.isOfType(current, haxe.ds.StringMap) ? cast current : new haxe.ds.StringMap<Dynamic>();
				for (k in [for (k in map.keys()) k])
					if (!Reflect.hasField(e.v, k)) map.remove(k);
				for (k in Reflect.fields(e.v))
					map.set(k, decode(Reflect.field(e.v, k), map.get(k)));
				return map;
			case "o":
				var o:Dynamic = current != null && Type.typeof(current) == TObject ? current : {};
				for (k in Reflect.fields(o))
					if (!Reflect.hasField(e.v, k)) Reflect.deleteField(o, k);
				for (k in Reflect.fields(e.v))
					Reflect.setField(o, k, decode(Reflect.field(e.v, k), Reflect.field(o, k)));
				return o;
			default:
				return null;
		}
	}
}
