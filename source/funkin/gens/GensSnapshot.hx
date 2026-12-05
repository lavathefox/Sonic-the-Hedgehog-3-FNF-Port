package gens;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;

class GensSnapshot
{
	static inline var MAX_DEPTH:Int = 8;
	static inline var MAX_NODES:Int = 8000;

	static var nodes:Int = 0;
	static var applied:Int = 0;

	public static function capture(skip:Array<Dynamic>):Dynamic
	{
		var state:FlxState = FlxG.state;
		if (state == null) return null;

		nodes = 0;
		var ignore:Array<Dynamic> = skip == null ? [] : skip;

		var sub:Dynamic = null;
		if (state.subState != null)
			sub = {cls: nameOf(state.subState), root: node(state.subState, 0, ignore)};

		return {cls: nameOf(state), root: node(state, 0, ignore), sub: sub, cams: captureCameras()};
	}

	public static function restore(snap:Dynamic):Int
	{
		var state:FlxState = FlxG.state;
		if (snap == null || state == null || Std.string(snap.cls) != nameOf(state)) return 0;

		applied = 0;
		try
		{
			apply(state, snap.root, 0);

			if (snap.sub != null && state.subState != null && Std.string(snap.sub.cls) == nameOf(state.subState))
				apply(state.subState, snap.sub.root, 0);

			applyCameras(snap.cams);
		}
		catch (e:Dynamic) {}
		return applied;
	}

	static function node(b:FlxBasic, depth:Int, skip:Array<Dynamic>):Dynamic
	{
		if (b == null) return null;

		var out:Dynamic = {c: nameOf(b), e: b.exists, a: b.alive, v: b.visible, ac: b.active};
		if (++nodes > MAX_NODES) return out;

		var spriteGroup:Bool = Std.isOfType(b, FlxSpriteGroup);

		if (Std.isOfType(b, FlxObject))
		{
			var o:FlxObject = cast b;
			out.x = o.x;
			out.y = o.y;

			if (!spriteGroup)
			{
				out.ang = o.angle;
				out.w = o.width;
				out.h = o.height;
				out.vx = o.velocity.x;
				out.vy = o.velocity.y;
				out.ax = o.acceleration.x;
				out.ay = o.acceleration.y;
			}
		}

		if (!spriteGroup && Std.isOfType(b, FlxSprite))
		{
			var s:FlxSprite = cast b;
			out.al = s.alpha;
			out.col = (s.color : Int);
			out.sx = s.scale.x;
			out.sy = s.scale.y;
			out.ox = s.offset.x;
			out.oy = s.offset.y;
			out.fx = s.flipX;
			out.fy = s.flipY;
			out.gk = graphicKey(b);

			if (s.animation != null && s.animation.curAnim != null)
			{
				var cur = s.animation.curAnim;
				out.an = {n: cur.name, f: cur.curFrame, p: cur.paused, fin: cur.finished};
			}
		}

		if (Std.isOfType(b, FlxText))
		{
			var t:FlxText = cast b;
			out.tx = t.text;
		}

		if (depth >= MAX_DEPTH) return out;

		var members:Array<Dynamic> = membersOf(b);
		if (members == null) return out;

		if (skip.indexOf(b) >= 0)
		{
			out.skip = true;
			return out;
		}

		var list:Array<Dynamic> = [];
		for (m in members)
			list.push(node(m, depth + 1, skip));
		out.m = list;
		return out;
	}

	static function apply(b:FlxBasic, n:Dynamic, depth:Int):Void
	{
		if (b == null || n == null) return;
		if (Std.string(n.c) != nameOf(b)) return;
		if (n.gk != null && Std.string(n.gk) != graphicKey(b)) return;

		applied++;

		if (depth > 0)
		{
			b.exists = n.e == true;
			b.alive = n.a == true;
			b.visible = n.v == true;
			b.active = n.ac == true;
		}

		if (n.x != null && Std.isOfType(b, FlxObject))
		{
			var o:FlxObject = cast b;
			o.x = num(n.x, o.x);
			o.y = num(n.y, o.y);

			if (n.ang != null)
			{
				o.angle = num(n.ang, o.angle);
				o.width = num(n.w, o.width);
				o.height = num(n.h, o.height);
				o.velocity.set(num(n.vx), num(n.vy));
				o.acceleration.set(num(n.ax), num(n.ay));
			}
		}

		if (n.al != null && Std.isOfType(b, FlxSprite))
		{
			var s:FlxSprite = cast b;
			s.alpha = num(n.al, 1);
			s.color = Std.int(num(n.col, -1));
			s.scale.set(num(n.sx, 1), num(n.sy, 1));
			s.offset.set(num(n.ox), num(n.oy));
			s.flipX = n.fx == true;
			s.flipY = n.fy == true;

			if (n.an != null) applyAnim(s, n.an);
		}

		if (n.tx != null && Std.isOfType(b, FlxText))
		{
			var t:FlxText = cast b;
			var want:String = Std.string(n.tx);
			if (t.text != want) t.text = want;
		}

		if (n.m == null) return;

		var members:Array<Dynamic> = membersOf(b);
		if (members == null) return;

		var saved:Array<Dynamic> = n.m;
		var count:Int = members.length < saved.length ? members.length : saved.length;
		for (i in 0...count)
			apply(members[i], saved[i], depth + 1);
	}

	static function applyAnim(s:FlxSprite, a:Dynamic):Void
	{
		if (s.animation == null) return;

		var name:String = Std.string(a.n);
		var cur = s.animation.curAnim;

		if (cur == null || cur.name != name)
		{
			if (!s.animation.exists(name)) return;
			s.animation.play(name, true);
			cur = s.animation.curAnim;
			if (cur == null) return;
		}

		var frame:Int = Std.int(num(a.f));
		if (frame >= 0 && frame < cur.numFrames) cur.curFrame = frame;
		cur.paused = a.p == true;
		@:privateAccess cur.finished = a.fin == true;
	}

	static function captureCameras():Array<Dynamic>
	{
		var out:Array<Dynamic> = [];
		if (FlxG.cameras == null) return out;

		for (c in FlxG.cameras.list)
		{
			var item:Dynamic = null;
			if (c != null) item = {sx: c.scroll.x, sy: c.scroll.y, z: c.zoom, ang: c.angle, al: c.alpha};
			out.push(item);
		}
		return out;
	}

	static function applyCameras(list:Dynamic):Void
	{
		if (list == null || FlxG.cameras == null) return;

		var saved:Array<Dynamic> = list;
		var cams = FlxG.cameras.list;
		if (saved.length != cams.length) return;

		for (i in 0...cams.length)
		{
			var c = cams[i];
			var s:Dynamic = saved[i];
			if (c == null || s == null) continue;

			c.scroll.set(num(s.sx), num(s.sy));
			c.zoom = num(s.z, c.zoom);
			c.angle = num(s.ang);
			c.alpha = num(s.al, 1);
		}
	}

	static function membersOf(b:FlxBasic):Array<Dynamic>
	{
		if (Std.isOfType(b, FlxSpriteGroup))
		{
			var sg:FlxSpriteGroup = cast b;
			return cast sg.members;
		}

		if (Std.isOfType(b, FlxTypedGroup))
		{
			var g:FlxTypedGroup<FlxBasic> = cast b;
			return cast g.members;
		}

		return null;
	}

	static function graphicKey(b:FlxBasic):String
	{
		if (!Std.isOfType(b, FlxSprite)) return "";

		var s:FlxSprite = cast b;
		return s.graphic != null && s.graphic.key != null ? s.graphic.key : "";
	}

	static function nameOf(o:Dynamic):String
	{
		var full:String = Type.getClassName(Type.getClass(o));
		return full == null ? "?" : full;
	}

	static function num(v:Dynamic, def:Float = 0):Float
	{
		if (v == null) return def;
		var f:Float = Std.parseFloat(Std.string(v));
		return (Math.isNaN(f) || !Math.isFinite(f)) ? def : f;
	}
}
