package backend.nx;

import backend.FS;

import haxe.Json;

typedef SwitchConfigData =
{
	var configVersion:Int;
	var emulatorMode:String;
	var emulatorSafe:Bool;
	var autoSafeMode:Bool;
	var logToFile:Bool;
	var logFlushEveryLine:Bool;
	var logStateChanges:Bool;
	var echoToStdout:Bool;
	var slowFrameMs:Int;
	var gcOnStateSwitch:Bool;
	var targetFps:Int;
	var forceNoAntialiasing:Bool;
	var disableShaders:Bool;
	var disableGpuCache:Bool;
	var lowQuality:Bool;
	var swapFaceButtons:Bool;
	var swapAB:Bool;
	var swapXY:Bool;
	var inputBackend:String;
	var stickAsDpad:Bool;
	var stickDeadzone:Float;
	var menuRepeat:Bool;
	var menuRepeatDelay:Float;
	var menuRepeatRate:Float;
	var mirrorMobileCodes:Bool;
	var pauseOnDisconnect:Bool;
	var joyConMode:String;
	var padLossGrace:Float;
	var padLossGraceEmulator:Float;
	var inputDebug:Bool;
}

class SwitchConfig
{
	public static inline var FILE_NAME:String = 'switch_config.json';

	public static var data(default, null):SwitchConfigData = defaults();
	public static var loadedFromFile(default, null):Bool = false;
	public static var lastError(default, null):String = '';

	public static function defaults():SwitchConfigData
	{
		return {
			configVersion: 6,
			emulatorMode: 'auto',
			emulatorSafe: true,
			autoSafeMode: true,
			logToFile: true,
			logFlushEveryLine: true,
			logStateChanges: true,
			echoToStdout: true,
			slowFrameMs: 250,
			gcOnStateSwitch: true,
			targetFps: 0,
			forceNoAntialiasing: false,
			disableShaders: false,
			disableGpuCache: false,
			lowQuality: false,
			swapFaceButtons: false,
			swapAB: false,
			swapXY: false,
			inputBackend: 'auto',
			stickAsDpad: true,
			stickDeadzone: 0.3,
			menuRepeat: true,
			menuRepeatDelay: 0.4,
			menuRepeatRate: 0.09,
			mirrorMobileCodes: true,
			pauseOnDisconnect: true,
			joyConMode: 'auto',
			padLossGrace: 1.5,
			padLossGraceEmulator: 3.0,
			inputDebug: false
		};
	}

	public static function load(path:String):Bool
	{
		data = defaults();
		loadedFromFile = false;
		lastError = '';

		#if sys
		try
		{
			if (!FS.exists(path))
			{
				save(path);
				return false;
			}

			var parsed:Dynamic = Json.parse(FS.getContent(path));
			var stored:Int = readInt(parsed, 'configVersion', 1);

			merge(parsed);
			loadedFromFile = true;

			if (stored < data.configVersion)
				save(path);

			return true;
		}
		catch (e:Dynamic)
		{
			lastError = Std.string(e);
			data = defaults();
		}
		#end

		return false;
	}

	public static function save(path:String):Bool
	{
		#if sys
		try
		{
			FS.createDirectory(haxe.io.Path.directory(path));
			FS.saveContent(path, Json.stringify(data, null, '  '));
			return true;
		}
		catch (e:Dynamic)
		{
			lastError = Std.string(e);
		}
		#end

		return false;
	}

	public static function get(key:String, ?fallback:Dynamic):Dynamic
	{
		if (key == null || !Reflect.hasField(data, key))
			return fallback;
		return Reflect.field(data, key);
	}

	public static function toJson():String
	{
		return Json.stringify(data);
	}

	static function merge(src:Dynamic):Void
	{
		if (src == null)
			return;

		var mode:String = readString(src, 'emulatorMode', data.emulatorMode).toLowerCase();
		data.emulatorMode = (mode == 'on' || mode == 'off') ? mode : 'auto';

		data.emulatorSafe = readBool(src, 'emulatorSafe', data.emulatorSafe);
		data.autoSafeMode = readBool(src, 'autoSafeMode', data.autoSafeMode);
		data.logToFile = readBool(src, 'logToFile', data.logToFile);
		data.logFlushEveryLine = readBool(src, 'logFlushEveryLine', data.logFlushEveryLine);
		data.logStateChanges = readBool(src, 'logStateChanges', data.logStateChanges);
		data.echoToStdout = readBool(src, 'echoToStdout', data.echoToStdout);
		data.slowFrameMs = Std.int(Math.max(0, readInt(src, 'slowFrameMs', data.slowFrameMs)));
		data.gcOnStateSwitch = readBool(src, 'gcOnStateSwitch', data.gcOnStateSwitch);
		data.targetFps = Std.int(Math.max(0, Math.min(240, readInt(src, 'targetFps', data.targetFps))));
		data.forceNoAntialiasing = readBool(src, 'forceNoAntialiasing', data.forceNoAntialiasing);
		data.disableShaders = readBool(src, 'disableShaders', data.disableShaders);
		data.disableGpuCache = readBool(src, 'disableGpuCache', data.disableGpuCache);
		data.lowQuality = readBool(src, 'lowQuality', data.lowQuality);

		data.swapFaceButtons = readBool(src, 'swapFaceButtons', data.swapFaceButtons);
		data.swapAB = readBool(src, 'swapAB', data.swapAB);
		data.swapXY = readBool(src, 'swapXY', data.swapXY);

		var backend:String = readString(src, 'inputBackend', data.inputBackend).toLowerCase();
		data.inputBackend = (backend == 'hid' || backend == 'sdl' || backend == 'both') ? backend : 'auto';

		data.stickAsDpad = readBool(src, 'stickAsDpad', data.stickAsDpad);
		data.stickDeadzone = bound(readFloat(src, 'stickDeadzone', data.stickDeadzone), 0.05, 0.9);
		data.menuRepeat = readBool(src, 'menuRepeat', data.menuRepeat);
		data.menuRepeatDelay = bound(readFloat(src, 'menuRepeatDelay', data.menuRepeatDelay), 0.1, 1.5);
		data.menuRepeatRate = bound(readFloat(src, 'menuRepeatRate', data.menuRepeatRate), 0.03, 0.5);
		data.mirrorMobileCodes = readBool(src, 'mirrorMobileCodes', data.mirrorMobileCodes);
		data.pauseOnDisconnect = readBool(src, 'pauseOnDisconnect', data.pauseOnDisconnect);

		var joy:String = readString(src, 'joyConMode', data.joyConMode).toLowerCase();
		data.joyConMode = (joy == 'on' || joy == 'off') ? joy : 'auto';
		data.padLossGrace = bound(readFloat(src, 'padLossGrace', data.padLossGrace), 0, 10);
		data.padLossGraceEmulator = bound(readFloat(src, 'padLossGraceEmulator', data.padLossGraceEmulator), 0, 15);
		data.inputDebug = readBool(src, 'inputDebug', data.inputDebug);
	}

	static function bound(value:Float, low:Float, high:Float):Float
	{
		return Math.max(low, Math.min(high, value));
	}

	static function readBool(src:Dynamic, key:String, fallback:Bool):Bool
	{
		var value:Dynamic = Reflect.field(src, key);
		return Std.isOfType(value, Bool) ? cast value : fallback;
	}

	static function readInt(src:Dynamic, key:String, fallback:Int):Int
	{
		var value:Dynamic = Reflect.field(src, key);
		return Std.isOfType(value, Float) ? Std.int(value) : fallback;
	}

	static function readFloat(src:Dynamic, key:String, fallback:Float):Float
	{
		var value:Dynamic = Reflect.field(src, key);
		return Std.isOfType(value, Float) ? cast value : fallback;
	}

	static function readString(src:Dynamic, key:String, fallback:String):String
	{
		var value:Dynamic = Reflect.field(src, key);
		return Std.isOfType(value, String) ? cast value : fallback;
	}
}
