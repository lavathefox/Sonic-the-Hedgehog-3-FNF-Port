package api;

import haxe.Timer;
#if sys
import sys.io.File;
#end

enum abstract LogLevel(Int) from Int to Int
{
	var DEBUG = 0;
	var INFO = 1;
	var WARN = 2;
	var ERROR = 3;
}

typedef LogEntry =
{
	var time:Float;
	var level:Int;
	var message:String;
}

class LogAPI
{
	public static var maxEntries:Int = 500;
	public static var minLevel:Int = LogLevel.DEBUG;
	public static var echoToTrace:Bool = true;

	static var entries:Array<LogEntry> = [];
	static var startTime:Float = Timer.stamp();

	public static function log(level:Int, message:String):Void
	{
		if (level < minLevel)
			return;

		entries.push({time: Timer.stamp() - startTime, level: level, message: message});
		while (entries.length > maxEntries)
			entries.shift();

		if (echoToTrace)
			trace('[' + levelName(level) + '] ' + message);
	}

	public static function debug(message:String):Void
	{
		log(LogLevel.DEBUG, message);
	}

	public static function info(message:String):Void
	{
		log(LogLevel.INFO, message);
	}

	public static function warn(message:String):Void
	{
		log(LogLevel.WARN, message);
	}

	public static function error(message:String):Void
	{
		log(LogLevel.ERROR, message);
	}

	public static function getEntries(level:Int = 0):Array<LogEntry>
	{
		return [for (e in entries) if (e.level >= level) e];
	}

	public static function count():Int
	{
		return entries.length;
	}

	public static function clear():Void
	{
		entries = [];
	}

	public static function toText(level:Int = 0):String
	{
		var lines:Array<String> = [];
		for (e in entries)
		{
			if (e.level < level)
				continue;
			lines.push('[' + Std.string(Math.round(e.time * 1000) / 1000) + '] [' + levelName(e.level) + '] ' + e.message);
		}
		return lines.join('\n');
	}

	public static function exportToFile(path:String):Bool
	{
		#if sys
		try
		{
			File.saveContent(path, toText());
			return true;
		}
		catch (e:Dynamic)
		{
			trace('LogAPI: could not export log -> ' + e);
		}
		#end
		return false;
	}

	public static function levelName(level:Int):String
	{
		return switch (level)
		{
			case 0: "DEBUG";
			case 1: "INFO";
			case 2: "WARN";
			case 3: "ERROR";
			default: "LOG";
		}
	}
}
