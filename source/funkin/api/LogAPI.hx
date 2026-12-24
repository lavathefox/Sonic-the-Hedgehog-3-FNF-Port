package api;

import haxe.Log;
import haxe.Timer;
#if sys
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

enum abstract LogLevel(Int) from Int to Int
{
	var DEBUG = 0;
	var INFO = 1;
	var WARN = 2;
	var ERROR = 3;

	public inline function getName():String
	{
		return switch (this)
		{
			case 0: "DEBUG";
			case 1: "INFO";
			case 2: "WARN";
			case 3: "ERROR";
			default: "LOG";
		}
	}
}

typedef LogEntry =
{
	var time:Float;
	var level:Int;
	var message:String;
}

class LogAPI
{
	public static var maxEntries(default, set):Int = 500;
	public static var minLevel:Int = LogLevel.DEBUG;
	public static var echoToTrace:Bool = true;
	public static var onLog:LogEntry->Void = null;

	static var entries:Array<LogEntry> = [];
	static var startTime:Float = Timer.stamp();
	static var notifying:Bool = false;

	public static function log(level:Int, message:String):Void
	{
		if (level < minLevel)
			return;

		var entry:LogEntry = {time: Timer.stamp() - startTime, level: level, message: message};
		entries.push(entry);
		trimEntries();

		if (echoToTrace)
			print('[${levelName(level)}] $message');

		notify(entry);
	}

	public static inline function debug(message:String):Void
	{
		log(LogLevel.DEBUG, message);
	}

	public static inline function info(message:String):Void
	{
		log(LogLevel.INFO, message);
	}

	public static inline function warn(message:String):Void
	{
		log(LogLevel.WARN, message);
	}

	public static inline function error(message:String):Void
	{
		log(LogLevel.ERROR, message);
	}

	public static function getEntries(level:Int = 0):Array<LogEntry>
	{
		return entries.filter(entry -> entry.level >= level);
	}

	public static function getLast(amount:Int, level:Int = 0):Array<LogEntry>
	{
		if (amount <= 0)
			return [];

		var filtered = getEntries(level);
		return filtered.slice(Std.int(Math.max(0, filtered.length - amount)));
	}

	public static function count(level:Int = 0):Int
	{
		var total = 0;
		for (entry in entries)
		{
			if (entry.level >= level)
				total++;
		}
		return total;
	}

	public static function clear():Void
	{
		entries.resize(0);
	}

	public static function toText(level:Int = 0):String
	{
		return getEntries(level).map(formatEntry).join('\n');
	}

	public static function exportToFile(path:String, level:Int = 0):Bool
	{
		#if sys
		if (path == null || path.length == 0)
			return false;

		try
		{
			var directory = Path.directory(path);
			if (directory.length > 0 && !FileSystem.exists(directory))
				FileSystem.createDirectory(directory);

			File.saveContent(path, toText(level));
			return true;
		}
		catch (e:Dynamic)
		{
			error('LogAPI: could not export log to "$path" -> $e');
		}
		#end
		return false;
	}

	public static function levelName(level:Int):String
	{
		return (level : LogLevel).getName();
	}

	static function formatEntry(entry:LogEntry):String
	{
		return '[${formatTime(entry.time)}] [${levelName(entry.level)}] ${entry.message}';
	}

	static function formatTime(time:Float):String
	{
		var totalMs = Math.floor(time * 1000);
		var minutes = Std.int(totalMs / 60000);
		var seconds = Std.int(totalMs / 1000) % 60;
		var ms = totalMs % 1000;
		return '${pad(minutes, 2)}:${pad(seconds, 2)}.${pad(ms, 3)}';
	}

	static inline function pad(value:Int, length:Int):String
	{
		return StringTools.lpad(Std.string(value), "0", length);
	}

	static inline function print(text:String):Void
	{
		Log.trace(text, null);
	}

	static function notify(entry:LogEntry):Void
	{
		if (onLog == null || notifying)
			return;

		notifying = true;
		try
		{
			onLog(entry);
		}
		catch (e:Dynamic)
		{
			print('[ERROR] LogAPI: onLog callback failed -> $e');
		}
		notifying = false;
	}

	static function trimEntries():Void
	{
		var excess = entries.length - maxEntries;
		if (excess > 0)
			entries.splice(0, excess);
	}

	static function set_maxEntries(value:Int):Int
	{
		maxEntries = value < 0 ? 0 : value;
		trimEntries();
		return maxEntries;
	}
}
