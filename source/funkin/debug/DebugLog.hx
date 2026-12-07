package debug;

import haxe.Timer;
import haxe.io.Path;

enum abstract LogLevel(Int) from Int to Int
{
	var TRACE = -2;
	var DEBUG = -1;
	var INFO = 0;
	var WARN = 1;
	var ERROR = 2;
	var FATAL = 3;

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
			case -2: 'TRACE';
			case -1: 'DEBUG';
			case 1: 'WARN';
			case 2: 'ERROR';
			case 3: 'FATAL';
			default: 'INFO';
		}
	}

	public function color():Int
	{
		return switch (this)
		{
			case -2: 0x8A8F98;
			case -1: 0x7FB3FF;
			case 1: 0xFFD84D;
			case 2: 0xFF6B6B;
			case 3: 0xFF2E63;
			default: -1;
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
	public static final LEVELS:Array<LogLevel> = [LogLevel.TRACE, LogLevel.DEBUG, LogLevel.INFO, LogLevel.WARN, LogLevel.ERROR, LogLevel.FATAL];

	public static var capacity:Int = 300;
	public static var maxMessageLength:Int = 400;

	public static var captureLevel:LogLevel = LogLevel.TRACE;
	public static var viewLevel:LogLevel = LogLevel.INFO;

	public static var onEntry:Null<LogEntry->Void> = null;

	public static var errorCount(default, null):Int = 0;
	public static var warningCount(default, null):Int = 0;

	static final entries:Array<LogEntry> = [];
	static final counts:Array<Int> = [0, 0, 0, 0, 0, 0];
	static final startStamp:Float = Timer.stamp();

	static var hooked:Bool = false;
	static var originalTrace:Null<Dynamic->?haxe.PosInfos->Void> = null;

	public static function verbose(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.TRACE, message, tag);
	}

	public static function debug(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.DEBUG, message, tag);
	}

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

	public static function fatal(message:Dynamic, ?tag:String):Void
	{
		add(LogLevel.FATAL, message, tag);
	}

	public static function add(level:LogLevel, message:Dynamic, ?tag:String):Void
	{
		if (level < captureLevel)
			return;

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

		final slot:Int = (level : Int) + 2;

		if (slot >= 0 && slot < counts.length)
			counts[slot]++;

		if (level >= LogLevel.ERROR)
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

			final text:String = Std.string(value);

			add(classify(text), text, where);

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

		for (i in 0...counts.length)
			counts[i] = 0;
	}

	public static inline function length():Int
	{
		return entries.length;
	}

	public static function levelCount(level:LogLevel):Int
	{
		final slot:Int = (level : Int) + 2;

		return slot >= 0 && slot < counts.length ? counts[slot] : 0;
	}

	public static function countAtLeast(minLevel:LogLevel):Int
	{
		var total:Int = 0;

		for (entry in entries)
		{
			if (entry.level >= minLevel)
				total++;
		}

		return total;
	}

	public static function levelSummary():String
	{
		return 'T ' + counts[0] + ' • D ' + counts[1] + ' • I ' + counts[2] + ' • W ' + counts[3] + ' • E ' + counts[4] + ' • F ' + counts[5];
	}

	public static function cycleViewLevel(step:Int = 1):LogLevel
	{
		var index:Int = LEVELS.indexOf(viewLevel);

		if (index < 0)
			index = 2;

		index = (((index + step) % LEVELS.length) + LEVELS.length) % LEVELS.length;
		viewLevel = LEVELS[index];

		return viewLevel;
	}

	public static function recent(count:Int, minLevel:LogLevel = LogLevel.INFO, skip:Int = 0):Array<LogEntry>
	{
		final result:Array<LogEntry> = [];
		var index:Int = entries.length - 1;
		var skipped:Int = 0;

		while (index >= 0 && result.length < count)
		{
			final entry:LogEntry = entries[index];

			if (entry.level >= minLevel)
			{
				if (skipped < skip)
					skipped++;
				else
					result.unshift(entry);
			}

			index--;
		}

		return result;
	}

	public static function search(term:String, count:Int = 20, minLevel:LogLevel = LogLevel.TRACE):Array<LogEntry>
	{
		final needle:String = term.toLowerCase();
		final result:Array<LogEntry> = [];
		var index:Int = entries.length - 1;

		while (index >= 0 && result.length < count)
		{
			final entry:LogEntry = entries[index];

			if (entry.level >= minLevel && (entry.text.toLowerCase().indexOf(needle) >= 0 || entry.tag.toLowerCase().indexOf(needle) >= 0))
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

	static function classify(text:String):LogLevel
	{
		final head:String = StringTools.ltrim(text).substr(0, 12).toLowerCase();

		if (startsWithAny(head, ['fatal', '[fatal']))
			return LogLevel.FATAL;

		if (startsWithAny(head, ['error', '[error', 'exception']))
			return LogLevel.ERROR;

		if (startsWithAny(head, ['warn', '[warn']))
			return LogLevel.WARN;

		if (startsWithAny(head, ['debug', '[debug']))
			return LogLevel.DEBUG;

		if (startsWithAny(head, ['verbose', '[verbose', 'trace', '[trace']))
			return LogLevel.TRACE;

		return LogLevel.INFO;
	}

	static function startsWithAny(text:String, prefixes:Array<String>):Bool
	{
		for (prefix in prefixes)
		{
			if (StringTools.startsWith(text, prefix))
				return true;
		}

		return false;
	}
}
