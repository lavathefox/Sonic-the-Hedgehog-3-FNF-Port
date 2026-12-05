package gens;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.tweens.misc.AngleTween;
import flixel.tweens.misc.ColorTween;
import flixel.tweens.misc.NumTween;
import flixel.tweens.misc.ShakeTween;
import flixel.tweens.misc.VarTween;
import flixel.util.FlxTimer;
import psychlua.LuaUtils;
import states.PlayState;

typedef LiveTween =
{
	var ref:FlxTween;
	var tag:String;
	var holder:String;
	var revive:Void->Void;
}

typedef LiveTimer =
{
	var ref:FlxTimer;
	var tag:String;
	var holder:String;
	var revive:Void->Void;
}

typedef LiveMotion =
{
	var tweens:Array<LiveTween>;
	var timers:Array<LiveTimer>;
}

@:access(flixel.tweens.FlxTween)
@:access(flixel.tweens.FlxTweenManager)
@:access(flixel.tweens.misc.VarTween)
@:access(flixel.tweens.misc.ColorTween)
@:access(flixel.tweens.misc.NumTween)
@:access(flixel.tweens.misc.AngleTween)
@:access(flixel.tweens.misc.ShakeTween)
@:access(flixel.util.FlxTimer)
@:access(flixel.util.FlxTimerManager)
class GensTweens
{
	public static function captureLive():LiveMotion
	{
		var paused = gamePaused();
		var tweens:Array<LiveTween> = [];
		var timers:Array<LiveTimer> = [];

		for (t in FlxTween.globalManager._tweens)
		{
			if (t == null || !supported(t) || t.finished || (paused && t.active)) continue;
			tweens.push({ref: t, tag: tagOf(t), holder: holderOf(t), revive: copyTween(t, paused ? true : t.active)});
		}

		for (t in FlxTimer.globalManager._timers)
		{
			if (t == null || t.finished || (paused && t.active)) continue;
			timers.push({ref: t, tag: tagOf(t), holder: holderOf(t), revive: copyTimer(t, paused ? true : t.active)});
		}

		return {tweens: tweens, timers: timers};
	}

	public static function restoreLive(snap:LiveMotion):Void
	{
		restoreLiveTimers(snap.timers);
		restoreLiveTweens(snap.tweens);
	}

	static function restoreLiveTweens(list:Array<LiveTween>):Void
	{
		var vars = GensRefs.variables();

		for (t in FlxTween.globalManager._tweens.copy())
		{
			if (t == null || !supported(t)) continue;
			var tag = tagOf(t);
			var holder = holderOf(t);
			var saved = Lambda.exists(list, function(s) return s.ref == t);
			if (!saved && tag == null && holder == null && t.onComplete != null) continue;

			FlxTween.globalManager.remove(t);
			if (tag != null) vars.remove(tag);
			if (holder != null) Reflect.setField(FlxG.state, holder, null);
		}

		var paused = gamePaused();
		for (s in list)
		{
			try
			{
				s.revive();
				if (dead(s.ref)) continue;
				if (FlxTween.globalManager._tweens.indexOf(s.ref) < 0) FlxTween.globalManager._tweens.push(s.ref);
				if (s.tag != null && vars != null) vars.set(s.tag, s.ref);
				if (s.holder != null) Reflect.setField(FlxG.state, s.holder, s.ref);
				snapValue(s.ref);
				if (paused) s.ref.active = false;
			}
			catch (e:Dynamic) {}
		}
	}

	static function restoreLiveTimers(list:Array<LiveTimer>):Void
	{
		var vars = GensRefs.variables();

		for (t in FlxTimer.globalManager._timers.copy())
		{
			if (t == null) continue;
			var tag = tagOf(t);
			var holder = holderOf(t);
			t.cancel();
			if (tag != null) vars.remove(tag);
			if (holder != null) Reflect.setField(FlxG.state, holder, null);
		}

		var paused = gamePaused();
		for (s in list)
		{
			s.revive();
			if (FlxTimer.globalManager._timers.indexOf(s.ref) < 0) FlxTimer.globalManager._timers.push(s.ref);
			if (s.tag != null && vars != null) vars.set(s.tag, s.ref);
			if (s.holder != null) Reflect.setField(FlxG.state, s.holder, s.ref);
			if (paused) s.ref.active = false;
		}
	}

	static function copyTimer(t:FlxTimer, active:Bool):Void->Void
	{
		var time = t.time;
		var loops = t.loops;
		var done = t.onComplete;
		var counter = t._timeCounter;
		var count = t._loopsCounter;
		var manager = t.manager;

		return function()
		{
			t.manager = manager;
			t.time = time;
			t.loops = loops;
			t.onComplete = done;
			t._timeCounter = counter;
			t._loopsCounter = count;
			t._inManager = true;
			t.finished = false;
			t.active = active;
		};
	}

	static function copyTween(t:FlxTween, active:Bool):Void->Void
	{
		var manager = t.manager;
		var duration = t.duration;
		var ease = t.ease;
		var onStart = t.onStart;
		var onUpdate = t.onUpdate;
		var onComplete = t.onComplete;
		var type = t.type;
		var scale = t.scale;
		var backward = t.backward;
		var executions = t.executions;
		var startDelay = t.startDelay;
		var loopDelay = t.loopDelay;
		var seconds = t._secondsSinceStart;
		var delayToUse = t._delayToUse;
		var running = t._running;
		var waiting = t._waitingForRestart;
		var next = t._nextTweenInChain;
		var chain = t._chainedTweens == null ? null : t._chainedTweens.copy();
		var links:Array<Void->Void> = chain == null ? [] : [for (c in chain) copyTween(c, c.active)];
		var extra = copyExtra(t);

		return function()
		{
			t._waitingForRestart = false;
			t.manager = manager;
			t.duration = duration;
			t.ease = ease;
			t.onStart = onStart;
			t.onUpdate = onUpdate;
			t.onComplete = onComplete;
			t.type = type;
			t.backward = backward;
			t.executions = executions;
			t.startDelay = startDelay;
			t.loopDelay = loopDelay;
			t.scale = scale;
			t.finished = false;
			t._secondsSinceStart = seconds;
			t._delayToUse = delayToUse;
			t._running = running;
			t._nextTweenInChain = next;
			t._chainedTweens = chain == null ? null : chain.copy();
			for (link in links) link();
			extra();
			t.active = active;
			t._waitingForRestart = waiting;
		};
	}

	static function copyExtra(t:FlxTween):Void->Void
	{
		if (Std.isOfType(t, VarTween))
		{
			var v:VarTween = cast t;
			var object = v._object;
			var properties = v._properties;
			var infos = [for (i in v._propertyInfos) Reflect.copy(i)];
			return function()
			{
				v._object = object;
				v._properties = properties;
				v._propertyInfos = [for (i in infos) Reflect.copy(i)];
			};
		}

		if (Std.isOfType(t, ColorTween))
		{
			var c:ColorTween = cast t;
			var sprite = c.sprite;
			var color = c.color;
			var from = c.startColor;
			var to = c.endColor;
			return function()
			{
				c.sprite = sprite;
				c.color = color;
				c.startColor = from;
				c.endColor = to;
			};
		}

		if (Std.isOfType(t, NumTween))
		{
			var n:NumTween = cast t;
			var value = n.value;
			var start = n._start;
			var range = n._range;
			var update = n._tweenFunction;
			return function()
			{
				n.value = value;
				n._start = start;
				n._range = range;
				n._tweenFunction = update;
			};
		}

		if (Std.isOfType(t, AngleTween))
		{
			var a:AngleTween = cast t;
			var sprite = a.sprite;
			var angle = a.angle;
			var start = a._start;
			var range = a._range;
			return function()
			{
				a.sprite = sprite;
				a.angle = angle;
				a._start = start;
				a._range = range;
			};
		}

		if (!Std.isOfType(t, ShakeTween)) return function() {};

		var s:ShakeTween = cast t;
		var sprite = s.sprite;
		var intensity = s.intensity;
		var axes = s.axes;
		var ox = s.initialOffset.x;
		var oy = s.initialOffset.y;
		return function()
		{
			s.sprite = sprite;
			s.intensity = intensity;
			s.axes = axes;
			s.initialOffset = new FlxPoint(ox, oy);
		};
	}

	static function supported(t:FlxTween):Bool
		return Std.isOfType(t, VarTween) || Std.isOfType(t, ColorTween) || Std.isOfType(t, NumTween) || Std.isOfType(t, AngleTween)
			|| Std.isOfType(t, ShakeTween);

	static function destroyed(o:Dynamic):Bool
	{
		if (o == null || !Std.isOfType(o, FlxSprite)) return false;
		var s:FlxSprite = cast o;
		return s.scale == null;
	}

	static function dead(t:FlxTween):Bool
	{
		if (Std.isOfType(t, VarTween)) return destroyed((cast t : VarTween)._object);
		if (Std.isOfType(t, ColorTween)) return destroyed((cast t : ColorTween).sprite);
		if (Std.isOfType(t, AngleTween)) return destroyed((cast t : AngleTween).sprite);
		if (Std.isOfType(t, ShakeTween)) return destroyed((cast t : ShakeTween).sprite);
		return false;
	}

	static function snapValue(t:FlxTween):Void
	{
		if (Std.isOfType(t, VarTween))
		{
			var v:VarTween = cast t;
			for (i in v._propertyInfos)
				if (!Math.isNaN(i.startValue)) Reflect.setProperty(i.object, i.field, i.startValue + i.range * v.scale);
		}
		else if (Std.isOfType(t, ColorTween))
		{
			var c:ColorTween = cast t;
			if (c.sprite != null)
			{
				c.sprite.color = c.color;
				c.sprite.alpha = c.color.alphaFloat;
			}
		}
		else if (Std.isOfType(t, AngleTween))
		{
			var a:AngleTween = cast t;
			if (a.sprite != null) a.sprite.angle = a.angle % 360;
		}
		else if (Std.isOfType(t, NumTween))
		{
			var n:NumTween = cast t;
			if (n._tweenFunction != null) n._tweenFunction(n.value);
		}
	}

	static function gamePaused():Bool
	{
		var pi = PlayState.instance;
		return pi != null && FlxG.state == pi && pi.paused;
	}

	static function tagOf(o:Dynamic):String
	{
		var vars = GensRefs.variables();
		if (vars != null)
			for (key => value in vars)
				if (value == o) return key;
		return null;
	}

	static function holderOf(o:Dynamic):String
	{
		for (name in GensRefs.stateFields())
			if (Reflect.field(FlxG.state, name) == o) return name;
		return null;
	}

	public static function capture(refs:GensRefs):Dynamic
	{
		var paused = gamePaused();
		var tweens:Array<Dynamic> = [];
		var timers:Array<Dynamic> = [];

		for (t in FlxTween.globalManager._tweens)
		{
			if (t == null || t.finished || (paused && t.active)) continue;
			try
			{
				var record = encodeTween(t, refs);
				if (record == null) continue;
				record.active = paused ? true : t.active;
				tweens.push(record);
			}
			catch (e:Dynamic) {}
		}

		for (t in FlxTimer.globalManager._timers)
		{
			if (t == null || t.finished || (paused && t.active)) continue;
			var tag = tagOf(t);
			if (tag == null) continue;
			timers.push({
				tag: tag,
				meta: LuaUtils.scriptCallbacks.get(tag),
				time: t.time,
				loops: t.loops,
				elapsed: t._timeCounter,
				count: t._loopsCounter,
				active: paused ? true : t.active
			});
		}

		return {tweens: tweens, timers: timers};
	}

	static function encodeTween(t:FlxTween, refs:GensRefs):Dynamic
	{
		var tag = tagOf(t);
		var out:Dynamic = {
			tag: tag,
			meta: tag == null ? null : LuaUtils.scriptCallbacks.get(tag),
			holder: holderOf(t),
			duration: t.duration,
			seconds: t._secondsSinceStart,
			delayToUse: t._delayToUse,
			startDelay: t.startDelay,
			loopDelay: t.loopDelay,
			executions: t.executions,
			type: (cast t.type : Int),
			backward: t.backward,
			running: t._running,
			scale: Math.isFinite(t.scale) ? t.scale : 0,
			ease: easeName(t.ease)
		};

		if (Std.isOfType(t, VarTween))
		{
			var v:VarTween = cast t;
			if (destroyed(v._object)) return null;
			var props:Array<Dynamic> = [];
			for (i in v._propertyInfos)
			{
				var path = refs.find(i.object);
				if (path == null) return null;
				props.push({
					path: path,
					cls: GensRefs.className(i.object),
					field: i.field,
					start: Math.isNaN(i.startValue) ? null : i.startValue,
					range: i.range
				});
			}
			if (props.length == 0) return null;
			out.props = props;
			return out;
		}

		if (Std.isOfType(t, ColorTween))
		{
			var c:ColorTween = cast t;
			var path = refs.find(c.sprite);
			if (path == null) return null;
			out.color = {path: path, cls: GensRefs.className(c.sprite), from: (c.startColor : Int), to: (c.endColor : Int)};
			return out;
		}

		return null;
	}

	static function easeName(ease:Dynamic):String
	{
		if (ease == null) return null;
		for (name in Type.getClassFields(FlxEase))
		{
			var fn:Dynamic = Reflect.field(FlxEase, name);
			if (Reflect.isFunction(fn) && Reflect.compareMethods(fn, ease)) return name;
		}
		return null;
	}

	public static function restore(data:Dynamic):Void
	{
		if (data == null) return;
		var vars = GensRefs.variables();

		if (vars != null)
			for (key in [for (k in vars.keys()) k])
			{
				var value:Dynamic = vars.get(key);
				if (Std.isOfType(value, FlxTween))
				{
					(cast value : FlxTween).cancel();
					vars.remove(key);
				}
				else if (Std.isOfType(value, FlxTimer))
				{
					(cast value : FlxTimer).cancel();
					vars.remove(key);
				}
			}

		var tweens:Array<Dynamic> = data.tweens;
		if (tweens != null)
			for (r in tweens)
				try
				{
					rebuildTween(r);
				}
				catch (e:Dynamic) {}

		var timers:Array<Dynamic> = data.timers;
		if (timers != null)
			for (r in timers)
				try
				{
					rebuildTimer(r);
				}
				catch (e:Dynamic) {}
	}

	static function target(r:Dynamic):Dynamic
	{
		var o:Dynamic = GensRefs.resolve(r.path);
		return o != null && GensRefs.className(o) == r.cls ? o : null;
	}

	static function rebuildTween(r:Dynamic):Void
	{
		var duration:Float = r.duration;
		if (duration <= 0) return;

		var options:Dynamic = {
			type: r.type,
			ease: r.ease == null ? null : Reflect.field(FlxEase, r.ease),
			startDelay: r.startDelay,
			loopDelay: r.loopDelay
		};
		var tween:FlxTween = null;

		if (r.props != null)
		{
			var props:Array<Dynamic> = r.props;
			var objects:Array<Dynamic> = [for (p in props) target(p)];
			if (objects.indexOf(null) >= 0) return;

			for (i in 0...props.length)
				FlxTween.cancelTweensOf(objects[i], [props[i].field]);

			var v:VarTween = FlxTween.tween(objects[0], {}, duration, options);
			v._propertyInfos = [
				for (i in 0...props.length)
					{
						object: objects[i],
						field: (props[i].field : String),
						startValue: props[i].start == null ? Math.NaN : (props[i].start : Float),
						range: (props[i].range : Float)
					}
			];
			tween = v;
		}
		else if (r.color != null)
		{
			var sprite:Dynamic = target(r.color);
			if (sprite == null) return;
			FlxTween.cancelTweensOf(sprite, ["color"]);
			tween = FlxTween.color(sprite, duration, (r.color.from : Int), (r.color.to : Int), options);
		}

		if (tween == null) return;

		tween.executions = r.executions;
		tween.backward = r.backward == true;
		tween.scale = r.scale;
		tween._running = r.running == true;
		tween._delayToUse = r.delayToUse;
		tween._secondsSinceStart = r.seconds;
		bindTween(tween, r);
		snapValue(tween);
		tween.active = r.active == true && !gamePaused();
	}

	static function bindTween(tween:FlxTween, r:Dynamic):Void
	{
		var vars = GensRefs.variables();
		var tag:String = r.tag;
		var holder:String = r.holder;
		var meta:Dynamic = r.meta;

		if (tag != null && vars != null)
		{
			vars.set(tag, tween);
			if (meta != null) LuaUtils.scriptCallbacks.set(tag, meta);
		}
		if (holder != null) Reflect.setField(FlxG.state, holder, tween);

		if (meta != null && meta.start != null) tween.onStart = function(_) notify(meta.start, meta.args);
		if (meta != null && meta.update != null) tween.onUpdate = function(_) notify(meta.update, meta.args);

		tween.onComplete = function(twn:FlxTween)
		{
			var kind:Int = (cast twn.type : Int);
			if (kind == (cast FlxTweenType.ONESHOT : Int) || (kind & (cast FlxTweenType.BACKWARD : Int)) != 0)
			{
				if (tag != null && vars != null) vars.remove(tag);
				if (holder != null) Reflect.setField(FlxG.state, holder, null);
			}
			if (meta != null && meta.complete != null) notify(meta.complete, meta.args);
		};
	}

	static function rebuildTimer(r:Dynamic):Void
	{
		var vars = GensRefs.variables();
		if (vars == null) return;

		var tag:String = r.tag;
		var meta:Dynamic = r.meta;
		var timer = new FlxTimer().start(r.time, function(tmr:FlxTimer)
		{
			if (tmr.finished) vars.remove(tag);
			if (meta != null && meta.complete != null)
			{
				var args:Array<Dynamic> = meta.args;
				notify(meta.complete, args.concat([tmr.loops, tmr.loopsLeft]));
			}
		}, Std.int(r.loops));

		timer._timeCounter = r.elapsed;
		timer._loopsCounter = Std.int(r.count);
		timer.active = r.active == true && !gamePaused();
		vars.set(tag, timer);
		if (meta != null) LuaUtils.scriptCallbacks.set(tag, meta);
	}

	static function notify(name:String, args:Array<Dynamic>):Void
	{
		if (PlayState.instance != null) PlayState.instance.callOnLuas(name, args);
	}
}
