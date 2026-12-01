package debug;

import haxe.Timer;
import haxe.io.Path;

enum abstract LogLevel(Int) from Int to Int
{
	var INFO = 0;
	var WARN = 1;
	var ERROR = 2;

	@:op(A < B) static inline function lt(a:LogLevel, b:LogLevel):Bool
		return (a : Int) < (b : Int);

	@:op(A <= B) static inline function lte(a:LogLevel, b:LogLevel):Bool
		return (a : Int) <= (b : Int);

	@:op(A > B) static inline function gt(a:LogLevel, b:LogLevel):Bool
		return (a : Int) > (b : Int);

	@:op(A >= B) static inline function gte(a:LogLevel, b:LogLevel):Bool
		return (a : Int) >= (b : Int);

	public function label():String
	{
		return switch (this)
		{
			case 1: 'WARN';
			case 2: 'ERROR';
			default: 'INFO';
		}
	}
}

typedef LogEntry =
{
	var time:Float;
	var level:LogLevel;
	var tag:String;
	var text:String;
}

class DebugLog
{
	public static var capacity:Int = 300;
	public static var maxMessageLength:Int = 400;

	public static var onEntry:Null<LogEntry->Void> = null;

	public static var errorCount(default, null):Int = 0;
	public static var warningCount(default, null):Int = 0;

	static final entries:Array<LogEntry> = [];
	static final startStamp:Float = Timer.stamp();

	static var hooked:Bool = false;
	static var originalTrace:Null<Dynamic->?haxe.PosInfos->Void> = null;

	public static function info(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.INFO, message, tag);
	}

	public static function warn(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.WARN, message, tag);
	}

	public static function error(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.ERROR, message, tag);
	}

	public static function add(level:LogLevel, message:Dynamic, ?tag:String):Void
	{
		var text:String = Std.string(message);

		if (text.length > maxMessageLength)
			text = text.substr(0, maxMessageLength) + '...';

		final entry:LogEntry = {
			time: Timer.stamp() - startStamp,
			level: level,
			tag: tag == null ? '' : tag,
			text: text
		};

		entries.push(entry);

		while (entries.length > capacity)
			entries.shift();

		if (level == LogLevel.ERROR)
			errorCount++;
		else if (level == LogLevel.WARN)
			warningCount++;

		if (onEntry != null)
			onEntry(entry);
	}

	public static function hookTrace():Void
	{
		if (hooked)
			return;

		hooked = true;
		originalTrace = haxe.Log.trace;

		haxe.Log.trace = function(value:Dynamic, ?pos:haxe.PosInfos):Void
		{
			var where:String = '';

			if (pos != null)
				where = Path.withoutDirectory(pos.fileName) + ':' + pos.lineNumber;

			add(LogLevel.INFO, value, where);

			if (originalTrace != null)
				originalTrace(value, pos);
		};
	}

	public static function unhookTrace():Void
	{
		if (!hooked)
			return;

		if (originalTrace != null)
			haxe.Log.trace = originalTrace;

		hooked = false;
		originalTrace = null;
	}

	public static function clear():Void
	{
		entries.resize(0);
		errorCount = 0;
		warningCount = 0;
	}

	public static inline function length():Int
	{
		return entries.length;
	}

	public static function recent(count:Int, minLevel:LogLevel = LogLevel.INFO):Array<LogEntry>
	{
		final result:Array<LogEntry> = [];
		var index:Int = entries.length - 1;

		while (index >= 0 && result.length < count)
		{
			final entry:LogEntry = entries[index];

			if (entry.level >= minLevel)
				result.unshift(entry);

			index--;
		}

		return result;
	}

	public static function format(entry:LogEntry):String
	{
		final seconds:Float = Math.round(entry.time * 1000) / 1000;
		final tag:String = entry.tag.length > 0 ? ' [' + entry.tag + ']' : '';

		return '[' + seconds + '] ' + entry.level.label() + tag + ' ' + entry.text;
	}

	public static function tail(count:Int = 50, minLevel:LogLevel = LogLevel.INFO):String
	{
		return [for (entry in recent(count, minLevel)) format(entry)].join('\n');
	}

	public static function dumpText():String
	{
		return [for (entry in entries) format(entry)].join('\n');
	}

	public static function dump():Null<String>
	{
		return DebugReport.writeFile('log', dumpText());
	}
}
