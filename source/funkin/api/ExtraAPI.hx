package api;

import flixel.FlxG;
import flixel.util.FlxColor;
import haxe.Json;
import haxe.Timer;

class ExtraAPI
{
	static var listeners:Map<String, Array<Dynamic->Void>> = new Map();
	static var logs:Array<String> = [];
	static var timers:Array<Timer> = [];
	static inline var MAX_LOGS:Int = 200;
	static inline var SAVE_FIELD:String = "extraAPI";

	public static function getVolume():Float
		return FlxG.sound == null ? 0 : FlxG.sound.volume;

	public static function setVolume(v:Float):Void
	{
		if (FlxG.sound != null) FlxG.sound.volume = Math.max(0, Math.min(1, v));
	}

	public static function toggleMute():Bool
	{
		if (FlxG.sound == null) return false;
		FlxG.sound.muted = !FlxG.sound.muted;
		return FlxG.sound.muted;
	}

	public static function getMusicTime():Float
		return (FlxG.sound != null && FlxG.sound.music != null) ? FlxG.sound.music.time : 0;

	public static function randomInt(min:Int, max:Int):Int
		return FlxG.random.int(min, max);

	public static function randomPick<T>(arr:Array<T>):Null<T>
		return (arr == null || arr.length == 0) ? null : arr[FlxG.random.int(0, arr.length - 1)];

	public static function clamp(v:Float, min:Float, max:Float):Float
		return v < min ? min : (v > max ? max : v);

	public static function lerp(a:Float, b:Float, t:Float):Float
		return a + (b - a) * clamp(t, 0, 1);

	public static function remap(v:Float, inMin:Float, inMax:Float, outMin:Float, outMax:Float):Float
		return inMax == inMin ? outMin : outMin + (v - inMin) * (outMax - outMin) / (inMax - inMin);

	public static function getTimeString():String
		return DateTools.format(Date.now(), "%Y-%m-%d %H:%M:%S");

	public static function on(name:String, cb:Dynamic->Void):Void
	{
		if (name == null || cb == null) return;
		var list = listeners.get(name);
		if (list == null) { list = []; listeners.set(name, list); }
		list.push(cb);
	}

	public static function off(name:String, ?cb:Dynamic->Void):Void
	{
		if (cb == null) { listeners.remove(name); return; }
		var list = listeners.get(name);
		if (list != null) list.remove(cb);
	}

	public static function emit(name:String, ?data:Dynamic):Int
	{
		var list = listeners.get(name);
		if (list == null) return 0;
		var n = 0;
		for (cb in list.copy())
		{
			try { cb(data); n++; }
			catch (e:Dynamic) log('event "$name" error: ' + Std.string(e));
		}
		return n;
	}

	public static function after(seconds:Float, cb:Void->Void):Void
		Timer.delay(function() { try cb() catch (e:Dynamic) log("after error: " + Std.string(e)); }, Std.int(Math.max(0, seconds) * 1000));

	public static function every(seconds:Float, cb:Void->Void):Timer
	{
		var t = new Timer(Std.int(Math.max(0.016, seconds) * 1000));
		t.run = function() { try cb() catch (e:Dynamic) log("every error: " + Std.string(e)); };
		timers.push(t);
		return t;
	}

	public static function stopAllTimers():Void
	{
		for (t in timers) t.stop();
		timers = [];
	}

	public static function shake(intensity:Float = 0.01, duration:Float = 0.3):Void
	{
		if (FlxG.camera != null) FlxG.camera.shake(intensity, duration);
	}

	public static function flash(color:Int = 0xFFFFFFFF, duration:Float = 0.4):Void
	{
		if (FlxG.camera != null) FlxG.camera.flash(color, duration);
	}

	public static function fadeOut(color:Int = 0xFF000000, duration:Float = 0.5):Void
	{
		if (FlxG.camera != null) FlxG.camera.fade(color, duration);
	}

	public static function anyKeyPressed():Bool
		return FlxG.keys != null && FlxG.keys.justPressed.ANY;

	public static function getMouse():{x:Float, y:Float}
		return FlxG.mouse == null ? {x: 0.0, y: 0.0} : {x: FlxG.mouse.x, y: FlxG.mouse.y};

	public static function getMemoryMB():Float
	{
		#if (cpp || hl || neko)
		return Math.round(openfl.system.System.totalMemory / 1048576 * 100) / 100;
		#else
		return 0;
		#end
	}

	public static function saveSet(key:String, value:Dynamic):Bool
	{
		if (key == null || key.length == 0 || FlxG.save == null || FlxG.save.data == null) return false;
		var root:Dynamic = Reflect.field(FlxG.save.data, SAVE_FIELD);
		if (root == null) { root = {}; Reflect.setField(FlxG.save.data, SAVE_FIELD, root); }
		Reflect.setField(root, key, value);
		try { FlxG.save.flush(); return true; } catch (e:Dynamic) { log("save error: " + Std.string(e)); return false; }
	}

	public static function saveGet(key:String, ?fallback:Dynamic):Dynamic
	{
		if (FlxG.save == null || FlxG.save.data == null) return fallback;
		var root:Dynamic = Reflect.field(FlxG.save.data, SAVE_FIELD);
		if (root == null || !Reflect.hasField(root, key)) return fallback;
		return Reflect.field(root, key);
	}

	public static function log(msg:String):Void
	{
		logs.push('[' + getTimeString() + '] ' + msg);
		if (logs.length > MAX_LOGS) logs.shift();
		#if debug trace(msg); #end
	}

	public static function getLogs():Array<String>
		return logs.copy();

	public static function openURL(url:String):Bool
	{
		if (url == null || !(StringTools.startsWith(url, "https://") || StringTools.startsWith(url, "http://"))) return false;
		FlxG.openURL(url);
		return true;
	}

	public static function toJSON(o:Dynamic):String
	{
		try return Json.stringify(o) catch (e:Dynamic) return "{}";
	}
}
