package backend.orbis;

import backend.PlatformUtil;

import haxe.CallStack;
import openfl.Lib;
import openfl.events.UncaughtErrorEvent;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class PS4Runtime
{
	public static inline var VERSION:String = '1.0.0';
	public static inline var TITLE_ID:String = 'SNFP30001';

	static final FOLDERS:Array<String> = ['mods', 'saves', 'crash', 'logs', 'shaderCrashes'];

	public static var initialized(default, null):Bool = false;
	public static var dataReady(default, null):Bool = false;
	public static var dataDir(default, null):String = '';

	public static function init():Void
	{
		if (initialized)
			return;
		initialized = true;
		dataDir = PlatformUtil.DATA_DIR;

		#if sys
		dataReady = ensureDir(dataDir);
		if (dataReady)
		{
			for (folder in FOLDERS)
				ensureDir(dataDir + '/' + folder);
		}
		#end

		try
		{
			Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught);
		}
		catch (e:Dynamic)
		{
			log('could not attach the crash logger: ' + e);
		}

		log('PS4Runtime ' + VERSION + ' title ' + TITLE_ID + ' data ' + dataDir + ' ready ' + dataReady);
	}

	public static function log(line:String):Void
	{
		trace('PS4: ' + line);
		#if sys
		if (!dataReady)
			return;
		try
		{
			var file = File.append(dataDir + '/logs/ps4.log', false);
			file.writeString(Date.now().toString() + ' ' + line + '\n');
			file.close();
		}
		catch (e:Dynamic) {}
		#end
	}

	static function onUncaught(event:UncaughtErrorEvent):Void
	{
		var report = 'uncaught: ' + Std.string(event.error) + '\n' + CallStack.toString(CallStack.exceptionStack(true));
		log(report);
		#if sys
		if (dataReady)
		{
			try
			{
				File.saveContent(dataDir + '/crash/crash-' + Date.now().toString().split(':').join('-').split(' ').join('_') + '.txt', report);
			}
			catch (e:Dynamic) {}
		}
		#end
	}

	#if sys
	static function ensureDir(path:String):Bool
	{
		try
		{
			if (!FileSystem.exists(path))
				FileSystem.createDirectory(path);
			return FileSystem.isDirectory(path);
		}
		catch (e:Dynamic)
		{
			trace('PS4: could not create ' + path + ' -> ' + e);
		}
		return false;
	}
	#end
}
