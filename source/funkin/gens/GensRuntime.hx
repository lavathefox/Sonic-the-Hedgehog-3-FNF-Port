package gens;

import flixel.FlxG;
import flixel.FlxState;
import gens.GensEffects.LiveEffects;
import gens.GensTweens.LiveMotion;

typedef LiveRuntime =
{
	var owner:FlxState;
	var motion:LiveMotion;
	var effects:LiveEffects;
}

class GensRuntime
{
	public static function capture(skip:Array<Dynamic>):Dynamic
	{
		var refs = new GensRefs();
		return {
			scripts: attempt(function() return GensScripts.capture()),
			effects: attempt(function() return GensEffects.capture(refs, skip)),
			motion: attempt(function() return GensTweens.capture(refs))
		};
	}

	public static function captureScripts():Dynamic
		return {scripts: attempt(function() return GensScripts.capture())};

	public static function captureLive(skip:Array<Dynamic>):LiveRuntime
		return {
			owner: FlxG.state,
			motion: attempt(function() return GensTweens.captureLive()),
			effects: attempt(function() return GensEffects.captureLive(skip))
		};

	public static function restore(data:Dynamic, live:LiveRuntime, skip:Array<Dynamic>):Void
	{
		if (data == null) return;
		var same = live != null && live.owner == FlxG.state;

		run(function() GensScripts.restore(data.scripts));

		if (same && live.effects != null)
			run(function() GensEffects.restoreLive(live.effects, skip));
		else
			run(function() GensEffects.restore(data.effects, skip));

		if (same && live.motion != null)
			run(function() GensTweens.restoreLive(live.motion));
		else
			run(function() GensTweens.restore(data.motion));
	}

	static function attempt<T>(fn:Void->T):T
	{
		try
		{
			return fn();
		}
		catch (e:Dynamic)
		{
			trace("save state: " + Std.string(e));
		}
		return null;
	}

	static function run(fn:Void->Void):Void
	{
		try
		{
			fn();
		}
		catch (e:Dynamic)
		{
			trace("load state: " + Std.string(e));
		}
	}
}
