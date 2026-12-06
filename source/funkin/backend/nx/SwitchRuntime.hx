package backend.nx;

import backend.FS;
import backend.PlatformUtil;
import backend.SwitchHeap;

import haxe.Timer;
import lime.app.Application;
import openfl.Lib;
import openfl.events.Event;

#if SWITCH_BUILD
@:keep
@:cppFileCode('
extern "C" {
	unsigned int hosversionGet(void);
	int appletGetOperationMode(void);
}
')
#end
class SwitchRuntime
{
	public static inline var VERSION:String = '1.2.0';

	static inline var MAX_SLOW_FRAME_LOGS:Int = 100;
	static inline var WARMUP_FRAMES:Int = 30;
	static inline var STABLE_FRAMES:Int = 600;
	static inline var MODE_POLL_FRAMES:Int = 30;
	static inline var BOOT_FLAG:String = 'crash/boot.flag';

	public static var initialized(default, null):Bool = false;
	public static var sdReady(default, null):Bool = false;
	public static var likelyEmulator(default, null):Bool = false;
	public static var safeMode(default, null):Bool = false;
	public static var bootFailures(default, null):Int = 0;
	public static var dataDir(default, null):String = '';
	public static var docked(default, null):Bool = false;

	static var attached:Bool = false;
	static var lastFrame:Float = 0;
	static var frameCount:Int = 0;
	static var slowFrameLogs:Int = 0;
	static var stableFrames:Int = -1;

	public static function init():Void
	{
		#if SWITCH_BUILD
		if (initialized)
			return;
		initialized = true;
		dataDir = PlatformUtil.DATA_DIR;

		try
		{
			ensureFolders();
			SwitchConfig.load(dataDir + '/' + SwitchConfig.FILE_NAME);
			likelyEmulator = detectEmulator();
			checkBootFlag();

			if (SwitchConfig.data.logToFile)
			{
				SwitchLog.open(dataDir + '/logs', SwitchConfig.data.logFlushEveryLine, SwitchConfig.data.echoToStdout);
				SwitchLog.hookTrace();
			}

			SwitchLog.breadcrumb('runtime init');
			SwitchLog.info(describe());
			if (SwitchConfig.lastError != '')
				SwitchLog.warn('switch_config.json: ' + SwitchConfig.lastError);
			if (bootFailures > 0)
				SwitchLog.warn('previous launch ended before the game became stable, failures in a row: ' + bootFailures);
		}
		catch (e:Dynamic) {}

		lastFrame = Timer.stamp();
		Lib.current.addEventListener(Event.ENTER_FRAME, onFrame);
		#end
	}

	public static function describe():String
	{
		#if SWITCH_BUILD
		return 'Sonic3 FNF Switch runtime ' + VERSION + ' | horizon ' + getHorizonVersion() + ' | heap ' + Math.round(getHeapMB()) + ' MB | emulator '
			+ (likelyEmulator ? 'likely' : 'unlikely') + ' | safe ' + (isSafe() ? 'on' : 'off') + ' | sd ' + (sdReady ? 'ready' : 'NOT ready')
			+ ' | config ' + (SwitchConfig.loadedFromFile ? 'loaded' : 'defaults');
		#else
		return 'not a Switch build';
		#end
	}

	public static function isSafe():Bool
		return safeMode || (likelyEmulator && SwitchConfig.data.emulatorSafe);

	public static function getHorizonVersion():String
	{
		var v:Int = nativeHosVersion();
		return ((v >> 16) & 0xFF) + '.' + ((v >> 8) & 0xFF) + '.' + (v & 0xFF);
	}

	public static function isDocked():Bool
	{
		#if SWITCH_BUILD
		return untyped __cpp__('(appletGetOperationMode() == 1)');
		#else
		return false;
		#end
	}

	public static function getHeapMB():Float
		return SwitchHeap.getHeapBytes() / 1048576;

	public static function getMemoryMB():Float
	{
		#if cpp
		return Math.round(openfl.system.System.totalMemory / 1048576 * 100) / 100;
		#else
		return 0;
		#end
	}

	public static function collectGarbage():Void
	{
		#if cpp
		cpp.vm.Gc.run(true);
		#end
	}

	public static function setTargetFps(fps:Int):Bool
	{
		if (fps < 1 || fps > 240 || FlxG.game == null)
			return false;
		FlxG.updateFramerate = fps;
		FlxG.drawFramerate = fps;
		return true;
	}

	#if SWITCH_BUILD
	static function nativeHosVersion():Int
		return untyped __cpp__('(int)hosversionGet()');

	static function ensureFolders():Void
	{
		FS.createDirectory(dataDir);
		for (folder in ['mods', 'saves', 'crash', 'logs', 'shaderCrashes'])
		{
			try
			{
				FS.createDirectory(dataDir + '/' + folder);
			}
			catch (e:Dynamic) {}
		}
		sdReady = FS.exists(dataDir) && FS.isDirectory(dataDir);
	}

	static function detectEmulator():Bool
	{
		switch (SwitchConfig.data.emulatorMode)
		{
			case 'on':
				return true;
			case 'off':
				return false;
			default:
		}
		return !FS.exists('sdmc:/atmosphere');
	}

	static function checkBootFlag():Void
	{
		if (sdReady)
		{
			var path:String = dataDir + '/' + BOOT_FLAG;

			try
			{
				if (FS.exists(path))
				{
					var previous:Null<Int> = Std.parseInt(StringTools.trim(FS.getContent(path)));
					bootFailures = (previous == null ? 0 : previous) + 1;
				}

				FS.saveContent(path, Std.string(bootFailures));
				stableFrames = 0;
			}
			catch (e:Dynamic) {}
		}

		safeMode = bootFailures > 0 && SwitchConfig.data.autoSafeMode;
	}

	static function clearBootFlag():Void
	{
		try
		{
			var path:String = dataDir + '/' + BOOT_FLAG;
			if (FS.exists(path))
				FS.deleteFile(path);
		}
		catch (e:Dynamic) {}
	}

	static function pollOperationMode():Void
	{
		var now:Bool = isDocked();
		if (now == docked)
			return;
		docked = now;
		SwitchLog.info('operation mode changed: ' + (now ? 'docked' : 'handheld'));
	}

	static function onFrame(_:Event):Void
	{
		var now:Float = Timer.stamp();
		var delta:Float = now - lastFrame;
		lastFrame = now;
		frameCount++;

		if (stableFrames >= 0)
		{
			stableFrames++;
			if (stableFrames >= STABLE_FRAMES)
			{
				stableFrames = -1;
				clearBootFlag();
				SwitchLog.breadcrumb('boot stable');
			}
		}

		if (!attached)
		{
			attachFlixel();
			return;
		}

		if (frameCount % MODE_POLL_FRAMES == 0)
			pollOperationMode();

		var limit:Int = SwitchConfig.data.slowFrameMs;
		if (limit > 0 && frameCount > WARMUP_FRAMES && delta * 1000 > limit && slowFrameLogs < MAX_SLOW_FRAME_LOGS)
		{
			slowFrameLogs++;
			SwitchLog.warn('slow frame: ' + Math.round(delta * 1000) + ' ms (last breadcrumb: ' + SwitchLog.lastBreadcrumb + ')');
		}
	}

	static function attachFlixel():Void
	{
		if (FlxG.game == null || FlxG.signals == null)
			return;

		attached = true;
		FlxG.signals.preStateSwitch.add(onPreStateSwitch);
		FlxG.signals.postStateSwitch.add(onPostStateSwitch);
		if (Application.current != null)
			Application.current.onExit.add(onExit);
		applyTuning();
		docked = isDocked();
		SwitchInput.attach();
		SwitchLog.breadcrumb('flixel attached, state ' + currentStateName() + ', ' + (docked ? 'docked' : 'handheld'));
	}

	static function onExit(_:Int):Void
	{
		clearBootFlag();
		SwitchLog.breadcrumb('exit');
		SwitchLog.close();
	}

	static function onPreStateSwitch():Void
	{
		if (SwitchConfig.data.logStateChanges)
			SwitchLog.breadcrumb('leaving state ' + currentStateName());
	}

	static function onPostStateSwitch():Void
	{
		if (SwitchConfig.data.logStateChanges)
			SwitchLog.breadcrumb('entered state ' + currentStateName());
		if (SwitchConfig.data.gcOnStateSwitch)
			collectGarbage();
		applyTuning();
	}

	static function applyTuning():Void
	{
		var cfg = SwitchConfig.data;
		var safe:Bool = isSafe();

		if (cfg.targetFps > 0)
			setTargetFps(cfg.targetFps);

		if (cfg.forceNoAntialiasing || safe)
		{
			FlxSprite.defaultAntialiasing = false;
			forcePref('antialiasing', false);
		}

		if (cfg.disableShaders || safe)
			forcePref('shaders', false);

		if (cfg.disableGpuCache || safe)
			forcePref('cacheOnGPU', false);

		if (cfg.lowQuality)
			forcePref('lowQuality', true);
	}

	static function forcePref(name:String, value:Dynamic):Void
	{
		var prefs:Dynamic = ClientPrefs.data;
		if (prefs != null && Reflect.hasField(prefs, name))
			Reflect.setField(prefs, name, value);
	}

	static function currentStateName():String
		return (FlxG.state == null) ? 'null' : Type.getClassName(Type.getClass(FlxG.state));
	#else
	static function nativeHosVersion():Int
		return 0;
	#end
}
