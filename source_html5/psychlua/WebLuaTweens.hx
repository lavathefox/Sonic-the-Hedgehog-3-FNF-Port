package psychlua;

#if html5
import flixel.FlxSprite;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

using StringTools;
using psychlua.WebLuaArgs;

class WebLuaTweens
{
	static inline function tweenKey(tag:String):String
		return 'tween_' + WebLuaUtils.formatVariable(tag);

	static inline function timerKey(tag:String):String
		return 'timer_' + WebLuaUtils.formatVariable(tag);

	public static function cancelTween(tag:String):Void
	{
		var k:String = tweenKey(tag);
		var vars = WebLuaUtils.variables();
		var t:FlxTween = vars.get(k);
		if (t != null)
		{
			t.cancel();
			t.destroy();
			vars.remove(k);
		}
	}

	public static function cancelTimer(tag:String):Void
	{
		var k:String = timerKey(tag);
		var vars = WebLuaUtils.variables();
		var t:FlxTimer = vars.get(k);
		if (t != null)
		{
			t.cancel();
			t.destroy();
			vars.remove(k);
		}
	}

	static function typeFromString(type:String):FlxTweenType
	{
		switch (type.toLowerCase().trim())
		{
			case "backward": return FlxTweenType.BACKWARD;
			case "looping" | "loop": return FlxTweenType.LOOPING;
			case "persist": return FlxTweenType.PERSIST;
			case "pingpong": return FlxTweenType.PINGPONG;
		}
		return FlxTweenType.ONESHOT;
	}

	static function start(tag:String, objName:String, target:Dynamic, props:Dynamic, duration:Float, ease:String, ?opts:Dynamic):Void
	{
		if (target == null)
		{
			trace('[WebLua] tween "' + tag + '": object "' + objName + '" not found');
			return;
		}
		cancelTween(tag);

		var type:FlxTweenType = FlxTweenType.ONESHOT;
		var startDelay:Float = 0;
		var loopDelay:Float = 0;
		var onStart:String = null;
		var onUpdate:String = null;
		var onComplete:String = null;
		if (opts != null)
		{
			if (opts.type != null) type = typeFromString(Std.string(opts.type));
			if (opts.startDelay != null) startDelay = opts.startDelay;
			if (opts.loopDelay != null) loopDelay = opts.loopDelay;
			if (opts.onStart != null) onStart = Std.string(opts.onStart);
			if (opts.onUpdate != null) onUpdate = Std.string(opts.onUpdate);
			if (opts.onComplete != null) onComplete = Std.string(opts.onComplete);
			if (opts.ease != null) ease = Std.string(opts.ease);
		}

		var k:String = tweenKey(tag);
		var tw:FlxTween = FlxTween.tween(target, props, duration, {
			ease: WebLuaUtils.easeFromString(ease),
			type: type,
			startDelay: startDelay,
			loopDelay: loopDelay,
			onStart: function(_:FlxTween)
			{
				if (onStart != null) WebLua.callAll(onStart, [tag]);
			},
			onUpdate: function(_:FlxTween)
			{
				if (onUpdate != null) WebLua.callAll(onUpdate, [tag]);
			},
			onComplete: function(_:FlxTween)
			{
				if (onComplete != null && onComplete.length > 0) WebLua.callAll(onComplete, [tag, objName]);
				WebLua.callAll("onTweenCompleted", [tag, objName]);
				if (type == FlxTweenType.ONESHOT || type == FlxTweenType.BACKWARD)
					WebLuaUtils.variables().remove(k);
			}
		});
		WebLuaUtils.variables().set(k, tw);
	}

	static function one(field:String, value:Float):Dynamic
	{
		var o:Dynamic = {};
		Reflect.setField(o, field, value);
		return o;
	}

	public static function register(vm:LuaVM):Void
	{
		for (p in ["X", "Y", "Angle", "Alpha"])
		{
			var field:String = p.toLowerCase();
			vm.register("doTween" + p, function(a:Array<Dynamic>):Dynamic
			{
				var obj:String = a.str(1, "");
				start(a.str(0, ""), obj, WebLuaUtils.getProp(obj), one(field, a.num(2, 0)), a.num(3, 1), a.str(4, "linear"));
				return null;
			});
		}

		vm.register("doTweenZoom", function(a:Array<Dynamic>):Dynamic
		{
			var obj:String = a.str(1, "");
			var t:Dynamic = WebLuaUtils.getProp(obj);
			if (t == null) t = WebLuaUtils.cameraFromString(obj);
			start(a.str(0, ""), obj, t, one("zoom", a.num(2, 1)), a.num(3, 1), a.str(4, "linear"));
			return null;
		});

		vm.register("doTweenColor", function(a:Array<Dynamic>):Dynamic
		{
			var tag:String = a.str(0, "");
			var obj:String = a.str(1, "");
			var spr:Dynamic = WebLuaUtils.getProp(obj);
			if (!Std.isOfType(spr, FlxSprite)) return null;
			cancelTween(tag);
			var from:FlxColor = spr.color;
			var to:FlxColor = WebLuaUtils.color(a.length > 2 ? a[2] : "FFFFFF");
			var k:String = tweenKey(tag);
			var tw:FlxTween = FlxTween.color(spr, a.num(3, 1), from, to, {
				ease: WebLuaUtils.easeFromString(a.str(4, "linear")),
				onComplete: function(_:FlxTween)
				{
					WebLuaUtils.variables().remove(k);
					WebLua.callAll("onTweenCompleted", [tag, obj]);
				}
			});
			WebLuaUtils.variables().set(k, tw);
			return null;
		});

		vm.register("startTween", function(a:Array<Dynamic>):Dynamic
		{
			var obj:String = a.str(1, "");
			var values:Dynamic = (a.length > 2 && a[2] != null) ? a[2] : {};
			var opts:Dynamic = a.length > 4 ? a[4] : null;
			start(a.str(0, ""), obj, WebLuaUtils.getProp(obj), values, a.num(3, 1), "linear", opts);
			return null;
		});

		vm.register("cancelTween", function(a:Array<Dynamic>):Dynamic
		{
			cancelTween(a.str(0, ""));
			return null;
		});

		vm.register("cancelTweensOf", function(a:Array<Dynamic>):Dynamic
		{
			var t:Dynamic = WebLuaUtils.getProp(a.str(0, ""));
			if (t != null) FlxTween.cancelTweensOf(t);
			return null;
		});

		vm.register("runTimer", function(a:Array<Dynamic>):Dynamic
		{
			var tag:String = a.str(0, "");
			cancelTimer(tag);
			var k:String = timerKey(tag);
			var timer:FlxTimer = new FlxTimer().start(a.num(1, 1), function(tmr:FlxTimer)
			{
				if (tmr.finished) WebLuaUtils.variables().remove(k);
				WebLua.callAll("onTimerCompleted", [tag, tmr.loops, tmr.loopsLeft]);
			}, a.integer(2, 1));
			WebLuaUtils.variables().set(k, timer);
			return null;
		});

		vm.register("cancelTimer", function(a:Array<Dynamic>):Dynamic
		{
			cancelTimer(a.str(0, ""));
			return null;
		});

		vm.register("isTweenRunning", function(a:Array<Dynamic>):Dynamic
			return WebLuaUtils.variables().exists(tweenKey(a.str(0, ""))));

		vm.register("isTimerRunning", function(a:Array<Dynamic>):Dynamic
			return WebLuaUtils.variables().exists(timerKey(a.str(0, ""))));
	}
}
#end
