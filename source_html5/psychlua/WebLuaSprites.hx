package psychlua;

#if html5
import backend.ClientPrefs;
import backend.Paths;
import flixel.FlxSprite;
import flixel.util.FlxAxes;
import states.PlayState;

using StringTools;
using psychlua.WebLuaArgs;

class WebLuaSprites
{
	static function aa():Bool
	{
		var d:Dynamic = ClientPrefs.data;
		return (d != null && d.antialiasing != null) ? d.antialiasing == true : true;
	}

	static function sprite(name:String):FlxSprite
	{
		var o:Dynamic = WebLuaUtils.getObject(name);
		if (Std.isOfType(o, FlxSprite))
		{
			var s:FlxSprite = cast o;
			return s;
		}
		return null;
	}

	static function lowestCharacterIndex():Int
	{
		var ps:PlayState = PlayState.instance;
		var best:Int = ps.members.length;
		var groups:Array<Dynamic> = [ps.boyfriendGroup, ps.dadGroup, ps.gfGroup];
		for (g in groups)
		{
			var i:Int = ps.members.indexOf(g);
			if (i >= 0 && i < best) best = i;
		}
		return best;
	}

	public static function destroyObject(tag:String):Void
	{
		var vars = WebLuaUtils.variables();
		var o:Dynamic = vars.get(tag);
		if (o == null) return;
		var t:Dynamic = WebLuaUtils.target();
		if (t.remove != null) t.remove(o, true);
		if (o.destroy != null) o.destroy();
		vars.remove(tag);
	}

	static function create(rawTag:String, x:Float, y:Float):FlxSprite
	{
		var tag:String = WebLuaUtils.formatVariable(rawTag);
		destroyObject(tag);
		var s:FlxSprite = new FlxSprite(x, y);
		s.antialiasing = aa();
		WebLuaUtils.variables().set(tag, s);
		return s;
	}

	static function indicesFrom(raw:Dynamic):Array<Int>
	{
		var out:Array<Int> = [];
		if (Std.isOfType(raw, String))
		{
			for (p in Std.string(raw).split(','))
			{
				var n:Null<Int> = Std.parseInt(p.trim());
				if (n != null) out.push(n);
			}
		}
		else
			for (v in WebLuaUtils.toArray(raw))
				out.push(Std.int(v));
		return out;
	}

	static function playAnim(obj:String, name:String, force:Bool, reverse:Bool, start:Int):Bool
	{
		var o:Dynamic = WebLuaUtils.getObject(obj);
		if (o == null) return false;
		var pa:Dynamic = Reflect.field(o, "playAnim");
		if (pa != null && Reflect.isFunction(pa))
			Reflect.callMethod(o, pa, [name, force, reverse, start]);
		else if (Reflect.field(o, "anim") != null)
			o.anim.play(name, force, reverse, start);
		else if (o.animation != null)
			o.animation.play(name, force, reverse, start);
		else
			return false;
		return true;
	}

	public static function register(vm:LuaVM):Void
	{
		vm.register("makeLuaSprite", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = create(a.str(0, ""), a.num(2, 0), a.num(3, 0));
			var img:String = a.str(1, "");
			if (img.length > 0) s.loadGraphic(Paths.image(img));
			s.active = true;
			return null;
		});

		vm.register("makeAnimatedLuaSprite", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = create(a.str(0, ""), a.num(2, 0), a.num(3, 0));
			var img:String = a.str(1, "");
			if (img.length > 0)
				s.frames = (a.str(4, "sparrow").toLowerCase() == "packer") ? Paths.getPackerAtlas(img) : Paths.getSparrowAtlas(img);
			return null;
		});

		vm.register("makeGraphic", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.makeGraphic(a.integer(1, 256), a.integer(2, 256), WebLuaUtils.color(a.length > 3 ? a[3] : "FFFFFF"));
			return true;
		});

		vm.register("addLuaSprite", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			var ps:PlayState = PlayState.instance;
			if (a.bool(1, false)) ps.add(s);
			else ps.insert(lowestCharacterIndex(), s);
			return true;
		});

		vm.register("removeLuaSprite", function(a:Array<Dynamic>):Dynamic
		{
			var tag:String = WebLuaUtils.formatVariable(a.str(0, ""));
			if (a.bool(1, true)) destroyObject(tag);
			else
			{
				var s:FlxSprite = sprite(tag);
				if (s != null) PlayState.instance.remove(s, true);
			}
			return null;
		});

		vm.register("luaSpriteExists", function(a:Array<Dynamic>):Dynamic
			return Std.isOfType(WebLuaUtils.variables().get(WebLuaUtils.formatVariable(a.str(0, ""))), FlxSprite));

		vm.register("setObjectCamera", function(a:Array<Dynamic>):Dynamic
		{
			var o:Dynamic = WebLuaUtils.getObject(a.str(0, ""));
			if (o == null) return false;
			o.cameras = [WebLuaUtils.cameraFromString(a.str(1, "camGame"))];
			return true;
		});

		vm.register("setScrollFactor", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.scrollFactor.set(a.num(1, 1), a.num(2, 1));
			return true;
		});

		vm.register("scaleObject", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.scale.set(a.num(1, 1), a.num(2, 1));
			if (a.bool(3, true)) s.updateHitbox();
			return true;
		});

		vm.register("setGraphicSize", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.setGraphicSize(a.integer(1, 0), a.integer(2, 0));
			if (a.bool(3, true)) s.updateHitbox();
			return true;
		});

		vm.register("updateHitbox", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.updateHitbox();
			return true;
		});

		vm.register("screenCenter", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			switch (a.str(1, "xy").toLowerCase())
			{
				case "x": s.screenCenter(FlxAxes.X);
				case "y": s.screenCenter(FlxAxes.Y);
				default: s.screenCenter();
			}
			return true;
		});

		vm.register("setBlendMode", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			s.blend = WebLuaUtils.blendModeFromString(a.str(1, "normal"));
			return true;
		});

		vm.register("setObjectOrder", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return false;
			var ps:PlayState = PlayState.instance;
			ps.remove(s, true);
			ps.insert(a.integer(1, 0), s);
			return true;
		});

		vm.register("getObjectOrder", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			return s == null ? -1 : PlayState.instance.members.indexOf(s);
		});

		vm.register("addAnimationByPrefix", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null || s.animation == null) return false;
			var name:String = a.str(1, "");
			s.animation.addByPrefix(name, a.str(2, name), a.num(3, 24), a.bool(4, true));
			if (s.animation.curAnim == null) s.animation.play(name, true);
			return true;
		});

		vm.register("addAnimationByIndices", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null || s.animation == null) return false;
			var name:String = a.str(1, "");
			s.animation.addByIndices(name, a.str(2, name), indicesFrom(a.length > 3 ? a[3] : null), "", a.num(4, 24), a.bool(5, false));
			if (s.animation.curAnim == null) s.animation.play(name, true);
			return true;
		});

		vm.register("addAnimation", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null || s.animation == null) return false;
			var name:String = a.str(1, "");
			s.animation.add(name, indicesFrom(a.length > 2 ? a[2] : null), a.num(3, 24), a.bool(4, true));
			if (s.animation.curAnim == null) s.animation.play(name, true);
			return true;
		});

		vm.register("objectPlayAnimation", function(a:Array<Dynamic>):Dynamic
			return playAnim(a.str(0, ""), a.str(1, ""), a.bool(2, false), false, a.integer(3, 0)));

		vm.register("playAnim", function(a:Array<Dynamic>):Dynamic
			return playAnim(a.str(0, ""), a.str(1, ""), a.bool(2, false), a.bool(3, false), a.integer(4, 0)));

		vm.register("getMidpointX", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return 0;
			var p = s.getMidpoint();
			var x:Float = p.x;
			p.put();
			return x;
		});

		vm.register("getMidpointY", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return 0;
			var p = s.getMidpoint();
			var y:Float = p.y;
			p.put();
			return y;
		});

		vm.register("getGraphicMidpointX", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return 0;
			var p = s.getGraphicMidpoint();
			var x:Float = p.x;
			p.put();
			return x;
		});

		vm.register("getGraphicMidpointY", function(a:Array<Dynamic>):Dynamic
		{
			var s:FlxSprite = sprite(a.str(0, ""));
			if (s == null) return 0;
			var p = s.getGraphicMidpoint();
			var y:Float = p.y;
			p.put();
			return y;
		});
	}
}
#end
