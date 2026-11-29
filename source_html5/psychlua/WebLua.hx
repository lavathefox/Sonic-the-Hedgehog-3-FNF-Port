package psychlua;

#if html5
import flixel.FlxG;
import openfl.utils.Assets;
import states.PlayState;

class WebLua
{
	public static var scripts:Array<LuaVM> = [];

	public static function loadScript(path:String):Bool
	{
		if (!LuaVM.available() || !Assets.exists(path)) return false;
		var vm = new LuaVM();
		registerApi(vm);
		if (!vm.doString(Assets.getText(path), path))
		{
			vm.close();
			return false;
		}
		scripts.push(vm);
		return true;
	}

	public static function callAll(fn:String, ?args:Array<Dynamic>):Void
		for (s in scripts) s.call(fn, args);

	public static function closeAll():Void
	{
		for (s in scripts) s.close();
		scripts = [];
	}

	static function resolve(path:String, root:Dynamic):Dynamic
	{
		var cur:Dynamic = root;
		for (part in path.split("."))
		{
			if (cur == null) return null;
			var n = Std.parseInt(part);
			cur = (n != null && Std.isOfType(cur, Array)) ? cur[n] : Reflect.getProperty(cur, part);
		}
		return cur;
	}

	static function setPath(path:String, root:Dynamic, value:Dynamic):Bool
	{
		var parts = path.split(".");
		var last = parts.pop();
		var target:Dynamic = parts.length == 0 ? root : resolve(parts.join("."), root);
		if (target == null) return false;
		Reflect.setProperty(target, last, value);
		return true;
	}

	static function registerApi(vm:LuaVM):Void
	{
		vm.register("debugPrint", function(a:Array<Dynamic>):Dynamic
		{
			trace(a.join(" "));
			return null;
		});
		vm.register("getProperty", function(a:Array<Dynamic>):Dynamic
			return resolve(Std.string(a[0]), PlayState.instance));
		vm.register("setProperty", function(a:Array<Dynamic>):Dynamic
			return setPath(Std.string(a[0]), PlayState.instance, a[1]));
		vm.register("getPropertyFromClass", function(a:Array<Dynamic>):Dynamic
		{
			var c = Type.resolveClass(Std.string(a[0]));
			return c == null ? null : resolve(Std.string(a[1]), c);
		});
		vm.register("setPropertyFromClass", function(a:Array<Dynamic>):Dynamic
		{
			var c = Type.resolveClass(Std.string(a[0]));
			return c == null ? false : setPath(Std.string(a[1]), c, a[2]);
		});
		vm.register("playSound", function(a:Array<Dynamic>):Dynamic
		{
			FlxG.sound.play(Paths.sound(Std.string(a[0])), a.length > 1 && a[1] != null ? a[1] : 1.0);
			return null;
		});
		vm.register("getRandomInt", function(a:Array<Dynamic>):Dynamic
			return FlxG.random.int(Std.int(a[0]), Std.int(a[1])));
		vm.register("getRandomFloat", function(a:Array<Dynamic>):Dynamic
			return FlxG.random.float(a[0], a[1]));
		vm.register("keyboardJustPressed", function(a:Array<Dynamic>):Dynamic
			return Reflect.getProperty(FlxG.keys.justPressed, Std.string(a[0]).toUpperCase()) == true);
	}
}
#end
