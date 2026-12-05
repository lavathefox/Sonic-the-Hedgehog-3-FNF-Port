package debug.tools;

import flixel.FlxG;
import lime.app.Application;

class BuildInfo
{
	public static function target():String
	{
		#if android
		return 'android';
		#elseif ios
		return 'ios';
		#elseif windows
		return 'windows';
		#elseif mac
		return 'mac';
		#elseif linux
		return 'linux';
		#elseif html5
		return 'html5';
		#else
		return 'unknown';
		#end
	}

	public static function runtime():String
	{
		#if cpp
		return 'hxcpp';
		#elseif hl
		return 'hashlink';
		#elseif html5
		return 'js';
		#else
		return 'other';
		#end
	}

	public static function configuration():String
	{
		#if debug
		return 'debug';
		#else
		return 'release';
		#end
	}

	public static function gameVersion():String
	{
		try
		{
			final meta = Application.current.meta;

			if (meta != null && meta.exists('version'))
				return meta.get('version');
		}
		catch (e:Dynamic) {}

		return 'unknown';
	}

	public static function flixelVersion():String
	{
		try
		{
			return Std.string(FlxG.VERSION);
		}
		catch (e:Dynamic) {}

		return 'unknown';
	}

	public static function describe():String
	{
		return 'Build: ' + target() + ' • ' + runtime() + ' • ' + configuration() + ' • Flixel ' + flixelVersion();
	}
}
