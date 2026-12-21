package backend;

import haxe.Json;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

class SwitchConfig
{
	public static inline var FILE_NAME:String = "switch_config.json";

	public static var layout(default, null):String = "positional";
	public static var stickDeadZone(default, null):Float = 0.2;
	public static var stickPress(default, null):Float = 0.55;
	public static var stickRelease(default, null):Float = 0.35;
	public static var sticksPlayNotes(default, null):Bool = true;
	public static var rightStickNavigates(default, null):Bool = true;
	public static var shouldersPlayNotes(default, null):Bool = true;
	public static var nintendoMenuButtons(default, null):Bool = true;
	public static var framerate(default, null):Int = 60;
	public static var hideCursor(default, null):Bool = true;
	public static var memoryCheckSeconds(default, null):Float = 15;
	public static var memoryLimitMB(default, null):Int = 700;
	public static var loadedFrom(default, null):String = "";

	static var loaded:Bool = false;

	public static function load():Void
	{
		if (loaded) return;
		loaded = true;
		#if sys
		for (path in candidates())
		{
			try
			{
				if (!FileSystem.exists(path) || FileSystem.isDirectory(path)) continue;
				apply(Json.parse(File.getContent(path)));
				loadedFrom = path;
				return;
			}
			catch (_:Dynamic) {}
		}
		#end
	}

	static function candidates():Array<String>
	{
		var list:Array<String> = [];
		#if sys
		try
		{
			list.push(Path.join([Sys.getCwd(), FILE_NAME]));
		}
		catch (_:Dynamic) {}
		try
		{
			var program = Sys.programPath();
			if (program != null && program.length > 0)
				list.push(Path.join([Path.directory(program), FILE_NAME]));
		}
		catch (_:Dynamic) {}
		#end
		list.push("sdmc:/switch/Sonic3-FNF-Port/" + FILE_NAME);
		list.push("sdmc:/config/Sonic3-FNF-Port/" + FILE_NAME);
		list.push("romfs:/" + FILE_NAME);
		return list;
	}

	static function apply(data:Dynamic):Void
	{
		if (data == null) return;
		var wanted = readString(data, "layout", layout);
		layout = wanted == "labels" ? "labels" : "positional";
		stickDeadZone = readFloat(data, "stickDeadZone", stickDeadZone, 0.05, 0.6);
		stickPress = readFloat(data, "stickPress", stickPress, 0.3, 0.95);
		stickRelease = readFloat(data, "stickRelease", stickRelease, 0.1, 0.9);
		if (stickRelease >= stickPress) stickRelease = Math.max(0.05, stickPress - 0.15);
		if (stickDeadZone > stickRelease) stickDeadZone = stickRelease;
		sticksPlayNotes = readBool(data, "sticksPlayNotes", sticksPlayNotes);
		rightStickNavigates = readBool(data, "rightStickNavigates", rightStickNavigates);
		shouldersPlayNotes = readBool(data, "shouldersPlayNotes", shouldersPlayNotes);
		nintendoMenuButtons = readBool(data, "nintendoMenuButtons", nintendoMenuButtons);
		framerate = Std.int(readFloat(data, "framerate", framerate, 30, 120));
		hideCursor = readBool(data, "hideCursor", hideCursor);
		memoryCheckSeconds = readFloat(data, "memoryCheckSeconds", memoryCheckSeconds, 2, 120);
		memoryLimitMB = Std.int(readFloat(data, "memoryLimitMB", memoryLimitMB, 128, 3000));
	}

	static function readFloat(data:Dynamic, field:String, fallback:Float, low:Float, high:Float):Float
	{
		var value:Dynamic = Reflect.field(data, field);
		if (value == null) return fallback;
		var parsed = Std.parseFloat(Std.string(value));
		if (Math.isNaN(parsed)) return fallback;
		return Math.max(low, Math.min(high, parsed));
	}

	static function readBool(data:Dynamic, field:String, fallback:Bool):Bool
	{
		var value:Dynamic = Reflect.field(data, field);
		return Std.isOfType(value, Bool) ? cast value : fallback;
	}

	static function readString(data:Dynamic, field:String, fallback:String):String
	{
		var value:Dynamic = Reflect.field(data, field);
		return Std.isOfType(value, String) ? cast value : fallback;
	}
}
