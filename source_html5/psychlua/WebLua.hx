package psychlua;

#if html5
import backend.ClientPrefs;
import backend.Conductor;
import backend.Paths;
import flixel.FlxG;
import openfl.utils.Assets;
import states.PlayState;

using StringTools;
using psychlua.WebLuaArgs;

class WebLua
{
	public static var scripts:Array<LuaVM> = [];
	public static var paths:Array<String> = [];

	public static inline function available():Bool
		return LuaVM.available();

	public static function isRunning(path:String):Bool
		return paths.indexOf(path) >= 0;

	public static function loadScript(path:String):Bool
	{
		if (!LuaVM.available() || !Assets.exists(path) || isRunning(path)) return false;
		var src:String = Assets.getText(path);
		if (src == null)
		{
			trace('[WebLua] ' + path + ' is not loaded yet');
			return false;
		}
		var vm = new LuaVM();
		registerApi(vm, path);
		if (!vm.doString(src, path))
		{
			vm.close();
			return false;
		}
		scripts.push(vm);
		paths.push(path);
		vm.call("onCreate");
		return true;
	}

	public static function loadFolder(dir:String):Int
	{
		var n:Int = 0;
		var found:Array<String> = [for (p in Assets.list()) if (p.startsWith(dir) && p.endsWith(".lua")) p];
		found.sort(function(a:String, b:String):Int return a < b ? -1 : (a > b ? 1 : 0));
		for (p in found)
			if (loadScript(p)) n++;
		return n;
	}

	public static function loadGameScripts(song:String, stage:String, ?noteTypes:Array<String>, ?events:Array<String>):Int
	{
		var n:Int = loadFolder(Paths.getSharedPath('scripts/'));
		if (loadScript(Paths.getSharedPath('stages/' + stage + '.lua'))) n++;
		if (noteTypes != null)
			for (t in noteTypes)
				if (loadScript(Paths.getSharedPath('custom_notetypes/' + t + '.lua'))) n++;
		if (events != null)
			for (e in events)
				if (loadScript(Paths.getSharedPath('custom_events/' + e + '.lua'))) n++;
		n += loadFolder(Paths.getSharedPath('data/' + song + '/'));
		trace('[WebLua] ' + n + ' script(s) loaded for ' + song);
		return n;
	}

	public static function unloadScript(path:String):Bool
	{
		var i:Int = paths.indexOf(path);
		if (i < 0) return false;
		scripts[i].close();
		scripts.splice(i, 1);
		paths.splice(i, 1);
		return true;
	}

	static function unloadVm(vm:LuaVM):Void
	{
		var i:Int = scripts.indexOf(vm);
		if (i >= 0) unloadScript(paths[i]);
		else vm.close();
	}

	public static function callAll(fn:String, ?args:Array<Dynamic>, ?ignoreStops:Bool = false):Dynamic
	{
		var ret:Dynamic = WebLuaUtils.Function_Continue;
		for (vm in scripts.copy())
		{
			var r:Dynamic = vm.call(fn, args);
			if (r == null || r == WebLuaUtils.Function_Continue) continue;
			if (!ignoreStops && (r == WebLuaUtils.Function_StopLua || r == WebLuaUtils.Function_StopAll))
			{
				ret = r;
				break;
			}
			ret = r;
		}
		return ret;
	}

	public static function setOnAll(name:String, value:Dynamic):Void
		for (s in scripts) s.setGlobal(name, value);

	public static function syncSongGlobals():Void
	{
		setOnAll("curBpm", Conductor.bpm);
		setOnAll("crochet", Conductor.crochet);
		setOnAll("stepCrochet", Conductor.stepCrochet);
		if (PlayState.SONG != null) setOnAll("songName", PlayState.SONG.song);
	}

	public static function closeAll():Void
	{
		for (s in scripts) s.close();
		scripts = [];
		paths = [];
	}

	static function registerApi(vm:LuaVM, path:String):Void
	{
		vm.setGlobal("Function_Stop", WebLuaUtils.Function_Stop);
		vm.setGlobal("Function_Continue", WebLuaUtils.Function_Continue);
		vm.setGlobal("Function_StopLua", WebLuaUtils.Function_StopLua);
		vm.setGlobal("Function_StopAll", WebLuaUtils.Function_StopAll);
		vm.setGlobal("scriptName", path);
		vm.setGlobal("buildTarget", "browser");
		vm.setGlobal("screenWidth", FlxG.width);
		vm.setGlobal("screenHeight", FlxG.height);
		vm.setGlobal("isStoryMode", PlayState.isStoryMode);
		if (PlayState.SONG != null) vm.setGlobal("songName", PlayState.SONG.song);
		vm.setGlobal("downscroll", Reflect.field(ClientPrefs.data, "downScroll") == true);
		vm.setGlobal("middlescroll", Reflect.field(ClientPrefs.data, "middleScroll") == true);

		vm.register("debugPrint", function(a:Array<Dynamic>):Dynamic
		{
			trace(a.join(" "));
			return null;
		});
		vm.register("getBuildTarget", function(a:Array<Dynamic>):Dynamic return "browser");

		vm.register("getProperty", function(a:Array<Dynamic>):Dynamic
		{
			var path:String = a.str(0, "");
			var v:Dynamic = WebLuaUtils.getProp(path);
			if (v == null) return null;
			var plain:Dynamic = WebLuaArgs.safe(v);
			return plain != null ? plain : WebLuaUtils.instanceMarker + "::" + path;
		});
		vm.register("setProperty", function(a:Array<Dynamic>):Dynamic
		{
			var v:Dynamic = a.length > 1 ? a[1] : null;
			if (a.bool(3, false)) v = WebLuaUtils.parseInstance(v);
			return WebLuaUtils.setProp(a.str(0, ""), v);
		});
		vm.register("getPropertyFromClass", function(a:Array<Dynamic>):Dynamic
		{
			var c:Dynamic = Type.resolveClass(a.str(0, ""));
			return c == null ? null : WebLuaArgs.safe(WebLuaUtils.getProp(a.str(1, ""), c));
		});
		vm.register("setPropertyFromClass", function(a:Array<Dynamic>):Dynamic
		{
			var c:Dynamic = Type.resolveClass(a.str(0, ""));
			if (c == null) return false;
			var v:Dynamic = a.length > 2 ? a[2] : null;
			if (a.bool(4, false)) v = WebLuaUtils.parseInstance(v);
			return WebLuaUtils.setProp(a.str(1, ""), v, c);
		});

		vm.register("getPropertyFromGroup", function(a:Array<Dynamic>):Dynamic
		{
			var grp:Dynamic = WebLuaUtils.getProp(a.str(0, ""));
			if (grp == null) return null;
			var idx:Int = a.integer(1, 0);
			var item:Dynamic = (grp.members != null) ? grp.members[idx] : (Std.isOfType(grp, Array) ? grp[idx] : null);
			if (item == null) return null;
			var v:String = a.str(2, "");
			return WebLuaArgs.safe(v.length == 0 ? item : WebLuaUtils.getProp(v, item));
		});
		vm.register("setPropertyFromGroup", function(a:Array<Dynamic>):Dynamic
		{
			var grp:Dynamic = WebLuaUtils.getProp(a.str(0, ""));
			if (grp == null) return false;
			var idx:Int = a.integer(1, 0);
			var item:Dynamic = (grp.members != null) ? grp.members[idx] : (Std.isOfType(grp, Array) ? grp[idx] : null);
			if (item == null) return false;
			var v:Dynamic = a.length > 3 ? a[3] : null;
			if (a.bool(5, false)) v = WebLuaUtils.parseInstance(v);
			return WebLuaUtils.setProp(a.str(2, ""), v, item);
		});

		vm.register("callMethod", function(a:Array<Dynamic>):Dynamic
		{
			var parts:Array<String> = a.str(0, "").split(".");
			var fn:String = parts.pop();
			var owner:Dynamic = parts.length == 0 ? WebLuaUtils.target() : WebLuaUtils.getProp(parts.join("."));
			return owner == null ? null : WebLuaArgs.safe(WebLuaUtils.callMethod(owner, fn, WebLuaUtils.toArray(a.length > 1 ? a[1] : null)));
		});
		vm.register("callMethodFromClass", function(a:Array<Dynamic>):Dynamic
		{
			var c:Dynamic = Type.resolveClass(a.str(0, ""));
			if (c == null) return null;
			var parts:Array<String> = a.str(1, "").split(".");
			var fn:String = parts.pop();
			var owner:Dynamic = parts.length == 0 ? c : WebLuaUtils.getProp(parts.join("."), c);
			return owner == null ? null : WebLuaArgs.safe(WebLuaUtils.callMethod(owner, fn, WebLuaUtils.toArray(a.length > 2 ? a[2] : null)));
		});

		vm.register("addLuaScript", function(a:Array<Dynamic>):Dynamic return loadScript(a.str(0, "")));
		vm.register("removeLuaScript", function(a:Array<Dynamic>):Dynamic return unloadScript(a.str(0, "")));
		vm.register("isRunning", function(a:Array<Dynamic>):Dynamic return isRunning(a.str(0, "")));
		vm.register("callOnLuas", function(a:Array<Dynamic>):Dynamic
			return WebLuaArgs.safe(callAll(a.str(0, ""), WebLuaUtils.toArray(a.length > 1 ? a[1] : null), a.bool(2, false))));
		vm.register("setOnLuas", function(a:Array<Dynamic>):Dynamic
		{
			setOnAll(a.str(0, ""), a.length > 1 ? a[1] : null);
			return null;
		});

		vm.register("checkFileExists", function(a:Array<Dynamic>):Dynamic return Assets.exists(a.str(0, "")));
		vm.register("getTextFromFile", function(a:Array<Dynamic>):Dynamic
		{
			var p:String = a.str(0, "");
			return Assets.exists(p) ? Assets.getText(p) : null;
		});
		vm.register("stringStartsWith", function(a:Array<Dynamic>):Dynamic return a.str(0, "").startsWith(a.str(1, "")));
		vm.register("stringEndsWith", function(a:Array<Dynamic>):Dynamic return a.str(0, "").endsWith(a.str(1, "")));
		vm.register("stringSplit", function(a:Array<Dynamic>):Dynamic return a.str(0, "").split(a.str(1, "")));
		vm.register("stringTrim", function(a:Array<Dynamic>):Dynamic return a.str(0, "").trim());
		vm.register("getRandomInt", function(a:Array<Dynamic>):Dynamic
			return FlxG.random.int(a.integer(0, 0), a.integer(1, 1), WebLuaUtils.toArray(a.length > 2 ? a[2] : null).map(function(v:Dynamic) return Std.int(v))));
		vm.register("getRandomFloat", function(a:Array<Dynamic>):Dynamic
			return FlxG.random.float(a.num(0, 0), a.num(1, 1)));
		vm.register("getRandomBool", function(a:Array<Dynamic>):Dynamic
			return FlxG.random.bool(a.num(0, 50)));

		WebLuaSprites.register(vm);
		WebLuaText.register(vm);
		WebLuaTweens.register(vm);
		WebLuaCamera.register(vm);
		WebLuaInput.register(vm);
		WebLuaGame.register(vm);
		WebLuaSonic.register(vm);
	}
}
#end
