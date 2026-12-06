package backend.nx;

import backend.FS;

import haxe.PosInfos;
import haxe.Timer;
#if sys
import sys.io.FileOutput;
#end

class SwitchLog
{
	public static inline var LOG_NAME:String = 'session.log';
	public static inline var PREVIOUS_LOG_NAME:String = 'session_prev.log';

	static inline var MAX_LINES:Int = 30000;

	public static var active(default, null):Bool = false;
	public static var path(default, null):String = '';
	public static var lastBreadcrumb(default, null):String = '(none)';

	#if sys
	static var output:FileOutput = null;
	#end
	static var flushEveryLine:Bool = true;
	static var echo:Bool = true;
	static var lines:Int = 0;
	static var startStamp:Float = 0;
	static var originalTrace:Dynamic = null;
	static var hooked:Bool = false;

	public static function open(dir:String, flushEvery:Bool, echoStdout:Bool):Bool
	{
		#if sys
		if (active)
			return true;

		flushEveryLine = flushEvery;
		echo = echoStdout;

		try
		{
			FS.createDirectory(dir);

			var current:String = dir + '/' + LOG_NAME;
			var previous:String = dir + '/' + PREVIOUS_LOG_NAME;

			if (FS.exists(current))
			{
				if (FS.exists(previous))
					FS.deleteFile(previous);
				FS.rename(current, previous);
			}

			output = FS.openWrite(current, false);
			path = current;
			startStamp = Timer.stamp();
			lines = 0;
			active = true;
			write('INFO', 'log opened', true);
			return true;
		}
		catch (e:Dynamic)
		{
			active = false;
			output = null;
		}
		#end

		return false;
	}

	public static function close():Void
	{
		#if sys
		if (output != null)
		{
			try
			{
				output.flush();
				output.close();
			}
			catch (e:Dynamic) {}
		}
		output = null;
		#end
		active = false;
	}

	public static function info(message:String):Void
		write('INFO', message, false);

	public static function warn(message:String):Void
		write('WARN', message, true);

	public static function error(message:String):Void
		write('ERROR', message, true);

	public static function breadcrumb(tag:String):Void
	{
		lastBreadcrumb = tag;
		write('CRUMB', tag, true);
	}

	public static function hookTrace():Void
	{
		if (hooked)
			return;
		hooked = true;
		originalTrace = haxe.Log.trace;

		haxe.Log.trace = function(v:Dynamic, ?infos:PosInfos):Void
		{
			var where:String = (infos != null) ? (infos.fileName + ':' + infos.lineNumber + ': ') : '';
			write('TRACE', where + Std.string(v), false);

			if (echo && originalTrace != null)
				Reflect.callMethod(null, originalTrace, [v, infos]);
		};
	}

	static function write(level:String, message:String, forceFlush:Bool):Void
	{
		#if sys
		if (!active || output == null)
			return;

		if (lines >= MAX_LINES)
		{
			if (lines == MAX_LINES)
			{
				lines++;
				rawWrite('[WARN] log limit reached, further lines are dropped\n', true);
			}
			return;
		}

		lines++;
		var stamp:Float = Math.round((Timer.stamp() - startStamp) * 1000) / 1000;
		rawWrite('[' + stamp + '] [' + level + '] ' + message + '\n', forceFlush);
		#end
	}

	#if sys
	static function rawWrite(text:String, forceFlush:Bool):Void
	{
		try
		{
			output.writeString(text);
			if (forceFlush || flushEveryLine)
				output.flush();
		}
		catch (e:Dynamic)
		{
			active = false;
		}
	}
	#end
}
