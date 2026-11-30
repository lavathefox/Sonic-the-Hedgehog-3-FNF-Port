package psychlua;

#if html5
import states.PlayState;

using StringTools;
using psychlua.WebLuaArgs;

class WebLuaGame
{
	static function stat(field:String, value:Float, relative:Bool):Void
	{
		var ps:Dynamic = PlayState.instance;
		if (ps == null) return;
		var cur:Float = 0;
		if (relative)
		{
			var old:Dynamic = Reflect.getProperty(ps, field);
			if (old != null) cur = old;
		}
		Reflect.setProperty(ps, field, Std.int(cur + value));
		WebLuaUtils.callMethod(ps, "RecalculateRating", []);
	}

	static function health(value:Float, relative:Bool):Void
	{
		var ps:Dynamic = PlayState.instance;
		if (ps == null) return;
		var cur:Float = 0;
		if (relative)
		{
			var old:Dynamic = Reflect.getProperty(ps, "health");
			if (old != null) cur = old;
		}
		Reflect.setProperty(ps, "health", cur + value);
	}

	public static function register(vm:LuaVM):Void
	{
		vm.register("addScore", function(a:Array<Dynamic>):Dynamic
		{
			stat("songScore", a.num(0, 0), true);
			return null;
		});
		vm.register("addMisses", function(a:Array<Dynamic>):Dynamic
		{
			stat("songMisses", a.num(0, 0), true);
			return null;
		});
		vm.register("addHits", function(a:Array<Dynamic>):Dynamic
		{
			stat("songHits", a.num(0, 0), true);
			return null;
		});
		vm.register("setScore", function(a:Array<Dynamic>):Dynamic
		{
			stat("songScore", a.num(0, 0), false);
			return null;
		});
		vm.register("setMisses", function(a:Array<Dynamic>):Dynamic
		{
			stat("songMisses", a.num(0, 0), false);
			return null;
		});
		vm.register("setHits", function(a:Array<Dynamic>):Dynamic
		{
			stat("songHits", a.num(0, 0), false);
			return null;
		});

		vm.register("addHealth", function(a:Array<Dynamic>):Dynamic
		{
			health(a.num(0, 0), true);
			return null;
		});
		vm.register("setHealth", function(a:Array<Dynamic>):Dynamic
		{
			health(a.num(0, 1), false);
			return null;
		});
		vm.register("getHealth", function(a:Array<Dynamic>):Dynamic
			return WebLuaArgs.safe(WebLuaUtils.getProp("health", PlayState.instance)));

		vm.register("setVar", function(a:Array<Dynamic>):Dynamic
		{
			var v:Dynamic = WebLuaUtils.parseInstance(a.length > 1 ? a[1] : null);
			WebLuaUtils.variables().set(a.str(0, ""), v);
			return WebLuaArgs.safe(v);
		});
		vm.register("getVar", function(a:Array<Dynamic>):Dynamic
			return WebLuaArgs.safe(WebLuaUtils.variables().get(a.str(0, ""))));
		vm.register("removeVar", function(a:Array<Dynamic>):Dynamic
			return WebLuaUtils.variables().remove(a.str(0, "")));

		vm.register("instanceArg", function(a:Array<Dynamic>):Dynamic
		{
			var s:String = WebLuaUtils.instanceMarker + "::" + a.str(0, "");
			if (a.length > 1 && a[1] != null) s += "::" + Std.string(a[1]);
			return s;
		});

		vm.register("createInstance", function(a:Array<Dynamic>):Dynamic
		{
			var name:String = a.str(0, "").trim().replace(".", "");
			var vars = WebLuaUtils.variables();
			if (vars.get(name) != null)
			{
				trace('[WebLua] createInstance: variable ' + name + ' is already being used');
				return false;
			}
			var cls:Dynamic = Type.resolveClass(a.str(1, ""));
			if (cls == null)
			{
				trace('[WebLua] createInstance: class ' + a.str(1, "") + ' not found');
				return false;
			}
			var args:Array<Dynamic> = [];
			if (a.length > 2 && Std.isOfType(a[2], Array)) args = WebLuaUtils.parseInstance(a[2]);
			var obj:Dynamic = null;
			try
			{
				obj = Type.createInstance(cls, args);
			}
			catch (e:Dynamic)
			{
				trace('[WebLua] createInstance: could not create ' + name + ': ' + Std.string(e));
			}
			if (obj == null) return false;
			vars.set(name, obj);
			return true;
		});
	}
}
#end
