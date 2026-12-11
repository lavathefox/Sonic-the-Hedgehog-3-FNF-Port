package backend;

import debug.DeviceMonitor;
import debug.FPSCounter;
import debug.FrameStats;
import debug.ThermalState;
import flixel.FlxG;
import flixel.util.FlxSave;
import haxe.Timer;
import openfl.system.System;
#if cpp
import cpp.vm.Gc;
#end
#if ((cpp || html5) && !SWITCH_BUILD)
import lime.graphics.opengl.GL;
#end
#if (windows && cpp)
import external.windows.WinAPI;
#end
#if SWITCH_BUILD
import backend.nx.SwitchRuntime;
#end

class Optimizer
{
	public static inline var OFF:Int = 0;
	public static inline var BALANCED:Int = 1;
	public static inline var PERFORMANCE:Int = 2;
	public static inline var EXTREME:Int = 3;

	public static final MODES:Array<String> = ['AUTO', 'OFF', 'BALANCED', 'PERFORMANCE', 'EXTREME'];

	public static final MEMORY_PROFILES:Array<String> = ['AUTO', 'STANDARD', 'LEAN', 'TIGHT', 'MINIMAL'];

	public static final FPS_LIMITS:Array<String> = #if SWITCH_BUILD ['DEFAULT', '30', '45', '60'] #else ['DEFAULT', '30', '60', '90', '120', '144', '240', 'SCREEN'] #end;

	public static var mode(default, null):String = 'AUTO';
	public static var memoryProfile(default, null):String = 'AUTO';
	public static var memoryLevel(default, null):Int = 0;
	public static var fpsLimit(default, null):String = 'DEFAULT';
	public static var powerCap(default, null):Int = 0;
	public static var pressure(default, null):Int = 0;
	public static var stressStep(default, null):Int = 0;
	public static final stats:FrameStats = new FrameStats(240);
	public static var level(default, null):Int = BALANCED;
	public static var initialized(default, null):Bool = false;
	public static var gcFrozen(default, null):Bool = false;

	public static var bits(default, null):Int = 64;
	public static var ramMb(default, null):Int = -1;
	public static var cores(default, null):Int = -1;
	public static var gpuName(default, null):String = '';
	public static var gpuVersion(default, null):String = '';
	public static var maxTexture(default, null):Int = -1;
	public static var weakness(default, null):Int = 0;

	static inline var STORE_NAME:String = 'optimizer_v1';
	static inline var REPORT_NAME:String = 'optimizer_report.txt';
	static inline var WINDOW_SECONDS:Float = 2.0;
	static inline var WARMUP_SECONDS:Float = 6.0;
	static inline var SLOW_RATIO:Float = 0.82;
	static inline var SLOW_WINDOWS_TO_ESCALATE:Int = 3;
	static inline var MEMORY_CHECK_SECONDS:Float = 1.0;
	static inline var MEMORY_CLEAN_COOLDOWN:Float = 8.0;
	static inline var MEMORY_CLEAN_MAX_COOLDOWN:Float = 120.0;
	static inline var MEGABYTE:Float = 1048576.0;
	static inline var GPU_PROBE_MAX_TRIES:Int = 5;
	static inline var GOOD_RATIO:Float = 0.95;
	static inline var GOOD_WINDOWS_TO_RECOVER:Int = 30;
	static inline var GOOD_WINDOWS_MAX:Int = 240;
	static inline var MIN_FPS:Int = 30;
	static inline var CALM_FPS:Int = 60;
	static inline var HOT_FPS:Int = 45;
	static inline var LOW_BATTERY_PERCENT:Int = 15;
	static inline var PRESSURE_HOT_SECONDS:Int = 5;
	static inline var PRESSURE_CALM_SECONDS:Int = 90;
	static inline var PRESSURE_MAX:Int = 3;
	static inline var PRESSURE_OVERSHOOT:Float = 1.2;

	static final STRESS_CAPS:Array<Int> = [0, 60, 45, 30];

	static final SOFTWARE_GPU:Array<String> = [
		'llvmpipe', 'swiftshader', 'software', 'gdi generic', 'microsoft basic', 'softpipe'
	];

	static final WEAK_GPU:Array<String> = [
		'mali-4', 'mali-t6', 'mali-t7', 'adreno (tm) 2', 'adreno (tm) 3', 'adreno 2', 'adreno 3',
		'mali-g31', 'mali-g51', 'adreno (tm) 50', 'powervr sgx', 'powervr rogue ge8', 'vivante', 'videocore', 'v3d', 'gma', 'geforce 7', 'geforce 8', 'geforce 9',
		'radeon hd 2', 'radeon hd 3', 'radeon x'
	];

	static var store:FlxSave;
	static var learned:Int = OFF;

	static var originals:Map<String, Dynamic> = new Map();
	static var applied:Map<String, Dynamic> = new Map();

	static var probed:Bool = false;
	static var gpuProbed:Bool = false;
	static var gpuTries:Int = 0;
	static var gpuScore:Int = 0;
	static var androidMajor:Int = -1;

	static var focusSaved:Bool = false;
	static var focusLostOriginal:Int = 60;

	static var lastStamp:Float = 0;
	static var stateAge:Float = 0;
	static var windowTime:Float = 0;
	static var windowFrames:Int = 0;
	static var windowDirty:Bool = false;
	static var slowWindows:Int = 0;
	static var goodWindows:Int = 0;
	static var recoverNeeded:Int = GOOD_WINDOWS_TO_RECOVER;
	static var recovered:Bool = false;
	static var pending:Bool = false;
	static var suspended:Bool = false;

	static var memoryTimer:Float = 0;
	static var cleanCooldown:Float = 0;
	static var cleanBackoff:Float = MEMORY_CLEAN_COOLDOWN;
	static var gcBase:Float = 0;
	static var hotSeconds:Int = 0;
	static var calmSeconds:Int = 0;

	public static function init():Void
	{
		#if OPTIMIZER_DISABLED
		return;
		#else
		if (initialized) return;
		initialized = true;

		loadStore();
		DeviceMonitor.update(true);
		probeHardware();
		lastStamp = Timer.stamp();

		FlxG.signals.postUpdate.add(onPostUpdate);
		FlxG.signals.preStateSwitch.add(onPreStateSwitch);
		FlxG.signals.postStateSwitch.add(onPostStateSwitch);
		FlxG.signals.focusLost.add(onFocusLost);

		apply();
		writeReport();
		trace(describe());
		#end
	}

	public static function release():Void
	{
		restoreAll();
	}

	public static function refresh():Void
	{
		apply();
	}

	public static function isLowEnd():Bool
	{
		return weakness >= 4 || memoryLevel >= 2;
	}

	public static function beforeSave():Void
	{
		for (field => value in applied)
		{
			var current:Dynamic = Reflect.field(ClientPrefs.data, field);

			if (current != value)
				originals.set(field, current);

			Reflect.setField(ClientPrefs.data, field, originals.get(field));
		}
	}

	public static function afterSave():Void
	{
		for (field => value in applied)
			Reflect.setField(ClientPrefs.data, field, value);
	}

	public static function suspend():Void
	{
		if (inSong()) return;

		suspended = true;
		restoreAll();
	}

	public static function resume():Void
	{
		if (!suspended) return;

		suspended = false;
		apply();
	}

	public static function setMode(newMode:String):Void
	{
		if (newMode == null) return;

		newMode = newMode.toUpperCase();

		if (MODES.indexOf(newMode) == -1) return;

		mode = newMode;
		stressStep = 0;

		if (mode == 'AUTO')
		{
			learned = OFF;
			recovered = false;
			recoverNeeded = GOOD_WINDOWS_TO_RECOVER;
		}

		saveStore();
		requestApply();
		writeReport();

		trace(describe());
	}

	public static function cycleMode(step:Int = 1):Void
	{
		setMode(MODES[wrapIndex(MODES.indexOf(mode) + step, MODES.length)]);
	}

	public static function setMemoryProfile(value:String):Void
	{
		if (value == null) return;

		value = value.toUpperCase();

		if (MEMORY_PROFILES.indexOf(value) == -1) return;

		memoryProfile = value;
		pressure = 0;
		hotSeconds = 0;
		calmSeconds = 0;
		saveStore();
		requestApply();
		writeReport();
	}

	public static function cycleMemoryProfile(step:Int = 1):Void
	{
		setMemoryProfile(MEMORY_PROFILES[wrapIndex(MEMORY_PROFILES.indexOf(memoryProfile) + step, MEMORY_PROFILES.length)]);
	}

	public static function memoryProfileName():String
	{
		return memoryProfile == 'AUTO' ? 'AUTO>' + ['STANDARD', 'LEAN', 'TIGHT', 'MINIMAL'][memoryLevel] : memoryProfile;
	}

	public static function memoryBudget():Float
	{
		return memoryCeiling();
	}

	public static function setFpsLimit(value:String):Void
	{
		if (value == null || FPS_LIMITS.indexOf(value) == -1) return;

		fpsLimit = value;
		saveStore();
		applyFramerate();
		writeReport();
	}

	public static function cycleFpsLimit(step:Int = 1):Void
	{
		setFpsLimit(FPS_LIMITS[wrapIndex(FPS_LIMITS.indexOf(fpsLimit) + step, FPS_LIMITS.length)]);
	}

	static function wrapIndex(index:Int, length:Int):Int
	{
		return ((index % length) + length) % length;
	}

	public static function applyFramerate():Void
	{
		if (FlxG.game == null || inEmulator()) return;

		var target:Int = ClientPrefs.data.framerate;
		var screen:Int = screenRate();
		var current:Int = initialized ? level : OFF;

		if (fpsLimit == 'SCREEN')
		{
			if (screen > 0)
				target = screen;
		}
		else if (fpsLimit != 'DEFAULT')
		{
			var chosen:Null<Int> = Std.parseInt(fpsLimit);

			if (chosen != null)
				target = chosen;
		}
		else if (current >= PERFORMANCE)
			target = capped(target, CALM_FPS);
		else if (current >= BALANCED && PlatformUtil.isMobile && screen > 0)
			target = capped(target, screen);

		if (PlatformUtil.isMobile && ClientPrefs.data.mobileBatterySaver)
			target = capped(target, CALM_FPS);

		if (current > OFF && powerCap > 0)
			target = capped(target, powerCap);

		if (current > OFF && stressStep > 0 && fpsLimit == 'DEFAULT')
			target = capped(target, STRESS_CAPS[stressStep]);

		if (target < MIN_FPS)
			target = MIN_FPS;

		if (target > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = target;
			FlxG.drawFramerate = target;
		}
		else
		{
			FlxG.drawFramerate = target;
			FlxG.updateFramerate = target;
		}
	}

	static inline function capped(value:Int, cap:Int):Int
	{
		return value > cap ? cap : value;
	}

	static function screenRate():Int
	{
		return Math.round(DeviceMonitor.refreshRate);
	}

	static function inSong():Bool
	{
		return Std.isOfType(FlxG.state, PlayState);
	}

	static function inEmulator():Bool
	{
		if (FlxG.state == null) return false;

		return Type.getClassName(Type.getClass(FlxG.state)) == 'states.GensState';
	}

	public static function flushMemory():Void
	{
		#if !html5
		if (!inSong())
			Paths.clearUnusedMemory();
		#end

		collect(true);
	}

	public static function describe():String
	{
		return 'Optimizer[mode=' + mode + ', level=' + levelName(level) + (pending ? ' (change pending)' : '') + ', fps limit=' + fpsLimit
			+ (powerCap > 0 ? ', power cap=' + powerCap : '') + (stressStep > 0 ? ', stress cap=' + STRESS_CAPS[stressStep] : '')
			+ ', gc=' + (gcFrozen ? 'frozen' : 'auto') + ', memory=' + memoryProfileName() + (pressure > 0 ? ', pressure=' + pressure : '')
			+ ', weakness=' + weakness + ', ' + DeviceMonitor.architecture() + ' ' + bits + '-bit]';
	}

	public static function report():String
	{
		stats.refresh();

		var lines:Array<String> = [
			'Optimizer report',
			'platform: ' + PlatformUtil.name,
			'mode: ' + mode,
			'level: ' + levelName(level),
			'learned level: ' + levelName(learned),
			'memory profile: ' + memoryProfileName(),
			'memory pressure: ' + pressure,
			'memory budget: ' + Math.round(memoryCeiling() / MEGABYTE) + ' MB',
			'memory used: ' + Math.round(usedMemory() / MEGABYTE) + ' MB',
			'fps limit: ' + fpsLimit,
			'stress fps cap: ' + (stressStep > 0 ? Std.string(STRESS_CAPS[stressStep]) : 'none'),
			'target fps: ' + FlxG.drawFramerate,
			'average fps: ' + Math.round(stats.avgFps),
			'1% low fps: ' + Math.round(stats.low1Fps),
			'hitches (recent frames): ' + stats.hitches,
			'screen refresh: ' + (screenRate() > 0 ? screenRate() + ' Hz' : 'unknown'),
			'weakness score: ' + weakness,
			'architecture: ' + DeviceMonitor.architecture() + ' (' + bits + '-bit)',
			'ram: ' + (ramMb > 0 ? ramMb + ' MB' : 'unknown'),
			'cpu cores: ' + (cores > 0 ? Std.string(cores) : 'unknown'),
			'gpu: ' + (gpuName != '' ? gpuName : 'unknown'),
			'gl version: ' + (gpuVersion != '' ? gpuVersion : 'unknown'),
			'max texture size: ' + (maxTexture > 0 ? Std.string(maxTexture) : 'unknown'),
			'android major: ' + (androidMajor > 0 ? Std.string(androidMajor) : 'n/a')
		];

		return lines.join('\n') + '\n';
	}

	public static function levelName(value:Int):String
	{
		switch (value)
		{
			case 0: return 'OFF';
			case 1: return 'BALANCED';
			case 2: return 'PERFORMANCE';
			default: return 'EXTREME';
		}
	}

	static function loadStore():Void
	{
		try
		{
			store = new FlxSave();

			if (!store.bind(STORE_NAME, CoolUtil.getSavePath()))
			{
				store = null;
				return;
			}

			var savedMode:Dynamic = store.data.mode;

			if (savedMode != null && MODES.indexOf(Std.string(savedMode)) != -1)
				mode = Std.string(savedMode);

			var savedLimit:Dynamic = store.data.fpsLimit;

			if (savedLimit != null && FPS_LIMITS.indexOf(Std.string(savedLimit)) != -1)
				fpsLimit = Std.string(savedLimit);

			var savedProfile:Dynamic = store.data.memoryProfile;

			if (savedProfile != null && MEMORY_PROFILES.indexOf(Std.string(savedProfile)) != -1)
				memoryProfile = Std.string(savedProfile);

			var savedLevel:Dynamic = store.data.learned;

			if (savedLevel != null)
			{
				learned = Std.int(savedLevel);

				if (learned < OFF) learned = OFF;
				if (learned > EXTREME) learned = EXTREME;
			}
		}
		catch (e:Dynamic)
		{
			store = null;
		}
	}

	static function saveStore():Void
	{
		if (store == null) return;

		try
		{
			store.data.mode = mode;
			store.data.fpsLimit = fpsLimit;
			store.data.memoryProfile = memoryProfile;
			store.data.learned = learned;
			store.flush();
		}
		catch (e:Dynamic) {}
	}

	static function writeReport():Void
	{
		#if sys
		try
		{
			var folder:String = PlatformUtil.getWritableDir();
			var path:String = haxe.io.Path.join([folder, REPORT_NAME]);
			sys.io.File.saveContent(path, report());
		}
		catch (e:Dynamic) {}
		#end
	}

	#if sys
	static function readProc(path:String):String
	{
		var input = sys.io.File.read(path, false);
		var text:String = input.readAll().toString();
		input.close();
		return text;
	}
	#end

	static function detectBits():Int
	{
		#if cpp
		try
		{
			return untyped __cpp__('(int)(sizeof(void*) * 8)');
		}
		catch (e:Dynamic) {}
		#end

		#if (x86_BUILD || HXCPP_M32 || HXCPP_ARMV7 || HXCPP_X86)
		return 32;
		#else
		return 64;
		#end
	}

	static function detectRamMb():Int
	{
		#if SWITCH_BUILD
		return 4096;
		#end

		if (DeviceMonitor.ramTotalBytes > 0)
			return Std.int(DeviceMonitor.ramTotalBytes / MEGABYTE);

		#if (windows && cpp)
		var total:Float = WinAPI.getTotalMemory();

		if (total > 0)
			return Std.int(total / MEGABYTE);
		#elseif mac
		var bytes:Float = Std.parseFloat(sysctl('hw.memsize'));

		if (!Math.isNaN(bytes) && bytes > 0)
			return Std.int(bytes / MEGABYTE);
		#elseif (sys && (android || linux))
		try
		{
			var text:String = readProc('/proc/meminfo');
			var reg:EReg = ~/MemTotal:\s+(\d+)\s*kB/;

			if (text != null && reg.match(text))
			{
				var kilobytes:Null<Int> = Std.parseInt(reg.matched(1));

				if (kilobytes != null)
					return Std.int(kilobytes / 1024);
			}
		}
		catch (e:Dynamic) {}
		#elseif html5
		var gigabytes:Dynamic = Reflect.field(js.Browser.navigator, 'deviceMemory');

		if (gigabytes != null)
			return Std.int((gigabytes : Float) * 1024);
		#end

		return -1;
	}

	#if mac
	static function sysctl(key:String):String
	{
		try
		{
			var process = new sys.io.Process('sysctl', ['-n', key]);
			var text:String = StringTools.trim(process.stdout.readAll().toString());
			process.close();
			return text;
		}
		catch (e:Dynamic) {}

		return '';
	}
	#end

	static function detectCores():Int
	{
		if (DeviceMonitor.cpuCores > 0)
			return DeviceMonitor.cpuCores;

		#if SWITCH_BUILD
		return 3;
		#elseif (sys && windows)
		var env:String = Sys.getEnv('NUMBER_OF_PROCESSORS');

		if (env != null)
		{
			var parsed:Null<Int> = Std.parseInt(env);

			if (parsed != null)
				return parsed;
		}
		#elseif mac
		var count:Null<Int> = Std.parseInt(sysctl('hw.ncpu'));

		if (count != null)
			return count;
		#elseif (sys && (android || linux))
		try
		{
			var text:String = readProc('/proc/cpuinfo');
			var count:Int = 0;

			if (text != null)
			{
				for (line in text.split('\n'))
				{
					if (StringTools.startsWith(line, 'processor'))
						count++;
				}
			}

			if (count > 0)
				return count;
		}
		catch (e:Dynamic) {}
		#elseif html5
		var threads:Dynamic = Reflect.field(js.Browser.navigator, 'hardwareConcurrency');

		if (threads != null)
			return Std.int(threads);
		#end

		return -1;
	}

	static function detectAndroidMajor():Int
	{
		#if (android && cpp)
		try
		{
			var version:String = lime.system.System.platformVersion;

			if (version != null)
			{
				var major:Null<Int> = Std.parseInt(version);

				if (major != null)
					return major;
			}
		}
		catch (e:Dynamic) {}
		#end

		return -1;
	}

	static function probeHardware():Void
	{
		if (probed) return;
		probed = true;

		bits = detectBits();
		ramMb = detectRamMb();
		cores = detectCores();
		androidMajor = detectAndroidMajor();

		probeGpu();
		weakness = computeWeakness();
	}

	static function probeGpu():Void
	{
		#if ((cpp || html5) && !SWITCH_BUILD)
		try
		{
			if (FlxG.stage == null || FlxG.stage.context3D == null) return;

			var renderer:Dynamic = GL.getParameter(GL.RENDERER);

			if (renderer == null) return;

			gpuName = Std.string(renderer);

			var version:Dynamic = GL.getParameter(GL.VERSION);

			if (version != null)
				gpuVersion = Std.string(version);

			var size:Null<Int> = Std.parseInt(Std.string(GL.getParameter(GL.MAX_TEXTURE_SIZE)));

			if (size != null)
				maxTexture = size;

			gpuScore = scoreGpu(gpuName.toLowerCase(), gpuVersion.toLowerCase());
			gpuProbed = true;
		}
		catch (e:Dynamic) {}
		#end
	}

	static function scoreGpu(renderer:String, version:String):Int
	{
		for (pattern in SOFTWARE_GPU)
		{
			if (renderer.indexOf(pattern) != -1)
				return 3;
		}

		var score:Int = 0;

		for (pattern in WEAK_GPU)
		{
			if (renderer.indexOf(pattern) != -1)
			{
				score = 2;
				break;
			}
		}

		if (score == 0 && renderer.indexOf('intel') != -1)
			score = 1;

		if (version.indexOf('opengl es 2') != -1)
			score += 1;

		return score;
	}

	static function computeWeakness():Int
	{
		var score:Int = 0;

		if (bits == 32)
			score += 2;

		if (ramMb > 0)
		{
			if (ramMb <= 1024) score += 4;
			else if (ramMb <= 1536) score += 3;
			else if (ramMb <= 2560) score += 2;
			else if (ramMb <= 4096) score += 1;
		}

		if (cores > 0)
		{
			if (cores <= 2) score += 2;
			else if (cores <= 4) score += 1;
		}

		score += gpuScore;

		#if html5
		if (js.Browser.navigator.userAgent.indexOf('Mobi') != -1)
			score += 2;
		#end

		if (maxTexture > 0)
		{
			if (maxTexture <= 2048) score += 2;
			else if (maxTexture <= 4096) score += 1;
		}

		if (androidMajor > 0)
		{
			if (androidMajor <= 5) score += 2;
			else if (androidMajor <= 7) score += 1;
		}

		return score;
	}

	static function retryGpuProbe():Void
	{
		gpuTries++;
		probeGpu();

		if (!gpuProbed) return;

		weakness = computeWeakness();

		if (mode == 'AUTO')
			requestApply();

		writeReport();
		trace(describe());
	}

	static function detectBaseLevel():Int
	{
		var detected:Int = BALANCED;

		if (weakness >= 7)
			detected = EXTREME;
		else if (weakness >= 4)
			detected = PERFORMANCE;

		if (bits == 32 && detected < PERFORMANCE)
			detected = PERFORMANCE;

		return detected;
	}

	static function autoLevel():Int
	{
		var base:Int = detectBaseLevel();
		return learned > base ? learned : base;
	}

	static function resolveLevel():Int
	{
		if (mode == 'OFF') return OFF;
		if (mode == 'BALANCED') return BALANCED;
		if (mode == 'PERFORMANCE') return PERFORMANCE;
		if (mode == 'EXTREME') return EXTREME;

		return autoLevel();
	}

	static function baseMemoryLevel():Int
	{
		var heap:Float = SwitchHeap.getHeapBytes() / MEGABYTE;

		if (heap > 0)
		{
			if (heap <= 256) return 3;
			if (heap <= 512) return 2;
			return 1;
		}

		var result:Int = 1;

		if (ramMb > 0)
		{
			if (ramMb <= 2048)
				result = 3;
			else if (ramMb <= 4096)
				result = 2;
		}

		if (weakness >= 7 && result < 2)
			result = 2;

		return result;
	}

	static function resolveMemoryLevel():Int
	{
		switch (memoryProfile)
		{
			case 'STANDARD': return 0;
			case 'LEAN': return 1;
			case 'TIGHT': return 2;
			case 'MINIMAL': return 3;
			default:
		}

		var base:Int = baseMemoryLevel();

		return pressure > base ? pressure : base;
	}

	static inline function effectiveMemoryLevel():Int
	{
		return memoryProfile == 'AUTO' && pressure > memoryLevel ? pressure : memoryLevel;
	}

	static inline function memoryScale():Float
	{
		return [1.0, 0.85, 0.7, 0.55][effectiveMemoryLevel()];
	}

	static function memoryProfileBlocked():Bool
	{
		#if SWITCH_BUILD
		return SwitchRuntime.isSafe();
		#else
		return false;
		#end
	}

	static function apply():Void
	{
		if (!initialized) return;

		pending = false;
		restoreAll();
		applyLevel();
	}

	static function requestApply():Void
	{
		if (!initialized) return;

		if (inSong())
		{
			pending = true;
			applyFramerate();
		}
		else
		{
			thawGc();
			apply();
			refreshGc();
		}
	}

	static function applyLevel():Void
	{
		level = resolveLevel();
		memoryLevel = resolveMemoryLevel();

		if (!suspended && level >= BALANCED)
		{
			#if !html5
			if (!PlatformUtil.isMobile && (bits == 32 || level >= PERFORMANCE))
				forceValue('cacheOnGPU', true);
			#end

			if (level >= PERFORMANCE)
			{
				forceValue('shaders', false);
				forceValue('lowQuality', true);
				forceValue('comboStacking', false);

				if (level >= EXTREME)
				{
					forceValue('antialiasing', false);
					forceValue('noteSplashes', false);
					forceMaxFloat('splashAlpha', 0.0);
				}
				else
					forceMaxFloat('splashAlpha', 0.35);
			}
		}

		if (!suspended && memoryLevel >= 1 && !memoryProfileBlocked())
		{
			#if !html5
			forceValue('cacheOnGPU', true);
			#end

			if (memoryLevel >= 2)
				forceMaxFloat('splashAlpha', 0.5);

			if (memoryLevel >= 3)
			{
				forceValue('lowQuality', true);
				forceValue('shaders', false);
				forceMaxFloat('splashAlpha', 0.2);
			}
		}

		applyFramerate();
		applyFocusLost();
	}

	static function remember(field:String, current:Dynamic):Void
	{
		if (!originals.exists(field))
			originals.set(field, current);
	}

	static function forceValue(field:String, value:Dynamic):Void
	{
		var current:Dynamic = Reflect.field(ClientPrefs.data, field);

		if (current == null || current == value) return;

		remember(field, current);
		applied.set(field, value);
		Reflect.setField(ClientPrefs.data, field, value);
	}

	static function forceMaxFloat(field:String, cap:Float):Void
	{
		var current:Dynamic = Reflect.field(ClientPrefs.data, field);

		if (current == null) return;

		var number:Float = current;

		if (number <= cap) return;

		remember(field, current);
		applied.set(field, cap);
		Reflect.setField(ClientPrefs.data, field, cap);
	}

	static function restoreAll():Void
	{
		for (field => value in originals)
			Reflect.setField(ClientPrefs.data, field, value);

		originals.clear();
		applied.clear();
	}

	static function applyFocusLost():Void
	{
		if (FlxG.game == null) return;

		if (!focusSaved)
		{
			focusLostOriginal = FlxG.game.focusLostFramerate;
			focusSaved = true;
		}

		if (level >= EXTREME)
			FlxG.game.focusLostFramerate = 10;
		else if (level >= PERFORMANCE)
			FlxG.game.focusLostFramerate = 20;
		else if (level >= BALANCED)
			FlxG.game.focusLostFramerate = 30;
		else
			FlxG.game.focusLostFramerate = focusLostOriginal;
	}

	static function onFocusLost():Void
	{
		if (!initialized || level < BALANCED || suspended || inSong()) return;

		thawGc();
		flushMemory();
	}

	static function onPreStateSwitch():Void
	{
		thawGc();

		if (pending)
			apply();
	}

	static function onPostStateSwitch():Void
	{
		lastStamp = Timer.stamp();
		stateAge = 0;
		resetWindow();
		slowWindows = 0;
		goodWindows = 0;
		memoryTimer = 0;
		cleanCooldown = 0;
		cleanBackoff = MEMORY_CLEAN_COOLDOWN;
		stats.reset();

		if (!gpuProbed && gpuTries < GPU_PROBE_MAX_TRIES)
			retryGpuProbe();

		applyFramerate();

		if (level >= BALANCED)
			collect(true);

		if (memoryLevel >= 1 && !inSong())
		{
			Paths.clearUnusedMemory();
			collect(true);
		}

		refreshGc();
	}

	static function resetWindow():Void
	{
		windowTime = 0;
		windowFrames = 0;
		windowDirty = false;
	}

	static function onPostUpdate():Void
	{
		#if (desktop && !OPTIMIZER_NO_HOTKEY)
		if (FlxG.keys.justPressed.F10)
		{
			cycleMode();

			if (FPSCounter.instance != null)
				FPSCounter.instance.showNotice('Optimizer: ' + mode + (pending ? ' (after this song)' : ''));
		}
		#end

		var now:Float = Timer.stamp();
		var delta:Float = now - lastStamp;
		lastStamp = now;

		if (delta > 0.5)
			windowDirty = true;
		else
			stats.push(delta * 1000);

		stateAge += delta;
		windowTime += delta;
		windowFrames++;

		if (windowTime >= WINDOW_SECONDS)
		{
			evaluateWindow();
			resetWindow();
		}

		if (cleanCooldown > 0)
			cleanCooldown -= delta;

		memoryTimer += delta;

		if (memoryTimer >= MEMORY_CHECK_SECONDS)
		{
			memoryTimer = 0;
			watchDevice();

			if (level > OFF)
				watchMemory();
		}
	}

	static function watchDevice():Void
	{
		DeviceMonitor.update();

		var cap:Int = 0;

		if (DeviceMonitor.thermal >= ThermalState.CRITICAL)
			cap = MIN_FPS;
		else if (DeviceMonitor.thermal >= ThermalState.SEVERE)
			cap = HOT_FPS;
		else if (!DeviceMonitor.charging && DeviceMonitor.batteryPercent >= 0 && DeviceMonitor.batteryPercent <= LOW_BATTERY_PERCENT)
			cap = HOT_FPS;
		else if (DeviceMonitor.powerSaver)
			cap = CALM_FPS;

		if (cap == powerCap) return;

		powerCap = cap;
		applyFramerate();
		resetWindow();
		windowDirty = true;
	}

	static function evaluateWindow():Void
	{
		if (mode != 'AUTO' || pending || suspended || powerCap > 0 || windowDirty || stateAge < WARMUP_SECONDS
			|| Std.isOfType(FlxG.state, LoadingState) || inEmulator())
		{
			slowWindows = 0;
			return;
		}

		var fps:Float = windowFrames / windowTime;
		var target:Float = FlxG.drawFramerate;
		var screen:Int = screenRate();

		if (screen > 0 && screen < target)
			target = screen;

		#if html5
		if (target > CALM_FPS)
			target = CALM_FPS;
		#end

		if (fps < target * SLOW_RATIO)
		{
			slowWindows++;
			goodWindows = 0;
		}
		else
		{
			slowWindows = 0;

			if (fps >= target * GOOD_RATIO)
				goodWindows++;
		}

		if (slowWindows >= SLOW_WINDOWS_TO_ESCALATE)
		{
			if (level < EXTREME)
			{
				slowWindows = 0;
				escalate();
			}
			else if (fpsLimit == 'DEFAULT')
				stress();
		}
		else if (goodWindows >= recoverNeeded)
		{
			if (stressStep > 0)
			{
				goodWindows = 0;
				recoverNeeded = recoverNeeded * 2 > GOOD_WINDOWS_MAX ? GOOD_WINDOWS_MAX : recoverNeeded * 2;
				relax();
			}
			else if (learned > detectBaseLevel())
			{
				goodWindows = 0;
				recover();
			}
		}
	}

	static function stress():Void
	{
		var next:Int = stressStep + 1;

		while (next < STRESS_CAPS.length && STRESS_CAPS[next] >= FlxG.drawFramerate)
			next++;

		slowWindows = 0;
		goodWindows = 0;

		if (next >= STRESS_CAPS.length) return;

		stressStep = next;
		applyFramerate();
		resetWindow();
		windowDirty = true;
		writeReport();

		trace('Optimizer: sustained low FPS -> ' + describe());
	}

	static function relax():Void
	{
		if (stressStep <= 0) return;

		stressStep--;
		slowWindows = 0;
		applyFramerate();
		resetWindow();
		windowDirty = true;
		writeReport();

		trace('Optimizer: stable FPS -> ' + describe());
	}

	static function escalate():Void
	{
		if (recovered && recoverNeeded < GOOD_WINDOWS_MAX)
			recoverNeeded *= 2;

		recovered = false;
		goodWindows = 0;
		changeLearned(level + 1, 'low FPS');
	}

	static function recover():Void
	{
		recovered = true;
		changeLearned(learned - 1, 'stable FPS');
	}

	static function changeLearned(value:Int, reason:String):Void
	{
		learned = value;
		saveStore();
		requestApply();
		writeReport();

		trace('Optimizer: ' + reason + ' -> ' + describe());
	}

	static function memoryCeiling():Float
	{
		var megabytes:Float;
		var heapMb:Float = SwitchHeap.getHeapBytes() / MEGABYTE;

		if (heapMb > 0)
			megabytes = heapMb * 0.55;
		else if (bits == 32)
			megabytes = PlatformUtil.isMobile ? 340 : 480;
		else
			megabytes = PlatformUtil.isMobile ? 520 : 640;

		if (ramMb > 0)
			megabytes = Math.min(megabytes, ramMb * 0.28);

		if (level >= EXTREME)
			megabytes *= 0.65;
		else if (level >= PERFORMANCE)
			megabytes *= 0.8;

		return megabytes * memoryScale() * MEGABYTE;
	}

	static function gcBudget():Float
	{
		var megabytes:Float = PlatformUtil.isMobile ? 80 : 160;

		if (SwitchHeap.getHeapBytes() > 0)
			megabytes = 48;

		if (bits == 32)
			megabytes *= 0.5;

		if (ramMb > 0 && ramMb <= 2048)
			megabytes *= 0.75;

		if (level >= EXTREME)
			megabytes *= 0.7;

		return megabytes * MEGABYTE;
	}

	static function usedMemory():Float
	{
		#if cpp
		return Gc.memInfo64(Gc.MEM_INFO_USAGE);
		#else
		return System.totalMemory;
		#end
	}

	static function trackPressure(used:Float):Void
	{
		var hot:Bool = DeviceMonitor.lowMemory || (isLowEnd() && used > memoryCeiling() * PRESSURE_OVERSHOOT);

		if (hot)
		{
			calmSeconds = 0;
			hotSeconds++;

			if (hotSeconds >= PRESSURE_HOT_SECONDS && pressure < PRESSURE_MAX)
			{
				hotSeconds = 0;
				pressure++;
				requestApply();
				writeReport();
				trace('Optimizer: memory pressure -> ' + describe());
			}
		}
		else
		{
			hotSeconds = 0;
			calmSeconds++;

			if (calmSeconds >= PRESSURE_CALM_SECONDS && pressure > 0)
			{
				calmSeconds = 0;
				pressure--;
				requestApply();
				writeReport();
				trace('Optimizer: memory calm -> ' + describe());
			}
		}
	}

	static function watchMemory():Void
	{
		#if !html5
		var used:Float = usedMemory();

		#if cpp
		if (gcFrozen && used > gcBase + gcBudget())
		{
			collect(false);
			gcBase = usedMemory();
			return;
		}
		#end

		if (memoryProfile == 'AUTO')
			trackPressure(used);

		if (DeviceMonitor.lowMemory)
			thawGc();

		if (cleanCooldown <= 0 && (DeviceMonitor.lowMemory || used > memoryCeiling()))
		{
			if (inSong() && !DeviceMonitor.lowMemory)
				collect(false);
			else
				flushMemory();

			var after:Float = usedMemory();

			cleanBackoff = after > used * 0.95 ? Math.min(cleanBackoff * 2, MEMORY_CLEAN_MAX_COOLDOWN) : MEMORY_CLEAN_COOLDOWN;
			cleanCooldown = cleanBackoff;
		}
		#end
	}

	static function collect(major:Bool):Void
	{
		#if cpp
		Gc.enable(true);
		Gc.run(major);

		if (major && memoryLevel >= 1)
			Gc.compact();

		if (gcFrozen)
			Gc.enable(false);
		#else
		System.gc();
		#end
	}

	static function refreshGc():Void
	{
		#if cpp
		if (level >= PERFORMANCE && inSong() && canFreezeGc())
			freezeGc();
		else
			thawGc();
		#end
	}

	static function canFreezeGc():Bool
	{
		return bits == 64 && !DeviceMonitor.lowMemory && (ramMb < 0 || ramMb > 2560) && SwitchHeap.getHeapBytes() <= 0;
	}

	static function freezeGc():Void
	{
		#if cpp
		if (gcFrozen) return;

		collect(true);
		gcBase = usedMemory();
		gcFrozen = true;
		Gc.enable(false);
		#end
	}

	static function thawGc():Void
	{
		#if cpp
		if (!gcFrozen) return;

		gcFrozen = false;
		Gc.enable(true);
		#end
	}
}
