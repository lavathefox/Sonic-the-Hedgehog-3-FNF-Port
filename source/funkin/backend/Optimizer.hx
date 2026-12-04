package backend;

import flixel.FlxG;
import flixel.util.FlxSave;
import haxe.Timer;
import openfl.system.System;
#if cpp
import cpp.vm.Gc;
#end
#if (cpp && !SWITCH_BUILD)
import lime.graphics.opengl.GL;
#end

class Optimizer
{
	public static inline var OFF:Int = 0;
	public static inline var BALANCED:Int = 1;
	public static inline var PERFORMANCE:Int = 2;
	public static inline var EXTREME:Int = 3;

	public static final MODES:Array<String> = ['AUTO', 'OFF', 'BALANCED', 'PERFORMANCE', 'EXTREME'];

	public static var mode(default, null):String = 'AUTO';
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

	static final SOFTWARE_GPU:Array<String> = [
		'llvmpipe', 'swiftshader', 'software', 'gdi generic', 'microsoft basic', 'softpipe'
	];

	static final WEAK_GPU:Array<String> = [
		'mali-4', 'mali-t6', 'mali-t7', 'adreno (tm) 2', 'adreno (tm) 3', 'adreno 2', 'adreno 3',
		'powervr sgx', 'vivante', 'videocore', 'gma', 'geforce 7', 'geforce 8', 'geforce 9',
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

	static var memoryTimer:Float = 0;
	static var cleanCooldown:Float = 0;
	static var cleanBackoff:Float = MEMORY_CLEAN_COOLDOWN;
	static var gcBase:Float = 0;

	public static function init():Void
	{
		#if OPTIMIZER_DISABLED
		return;
		#else
		if (initialized) return;
		initialized = true;

		loadStore();
		probeHardware();
		lastStamp = Timer.stamp();

		FlxG.signals.postUpdate.add(onPostUpdate);
		FlxG.signals.preStateSwitch.add(onPreStateSwitch);
		FlxG.signals.postStateSwitch.add(onPostStateSwitch);

		applyLevel();
		writeReport();
		trace(describe());
		#end
	}

	public static function refresh():Void
	{
		originals.clear();
		applied.clear();

		if (!initialized)
		{
			init();
			return;
		}

		applyLevel();
	}

	public static function beforeSave():Void
	{
		for (field => value in applied)
		{
			var current:Dynamic = Reflect.field(ClientPrefs.data, field);

			if (current == value)
				Reflect.setField(ClientPrefs.data, field, originals.get(field));
			else
				originals.set(field, current);
		}
	}

	public static function afterSave():Void
	{
		restoreAll();

		if (initialized)
			applyLevel();
	}

	public static function setMode(newMode:String):Void
	{
		if (newMode == null) return;

		newMode = newMode.toUpperCase();

		if (MODES.indexOf(newMode) == -1) return;

		mode = newMode;

		if (mode == 'AUTO')
			learned = OFF;

		saveStore();
		thawGc();
		restoreAll();
		applyLevel();
		refreshGc();
		writeReport();

		trace(describe());
	}

	public static function cycleMode():Void
	{
		var index:Int = MODES.indexOf(mode) + 1;

		if (index >= MODES.length)
			index = 0;

		setMode(MODES[index]);
	}

	public static function flushMemory():Void
	{
		#if !html5
		if (!Std.isOfType(FlxG.state, PlayState))
			Paths.clearUnusedMemory();
		#end

		collect(true, false);
	}

	public static function describe():String
	{
		return 'Optimizer[mode=' + mode + ', level=' + levelName(level) + ', gc=' + (gcFrozen ? 'frozen' : 'auto')
			+ ', weakness=' + weakness + ', ' + bits + '-bit]';
	}

	public static function report():String
	{
		var lines:Array<String> = [
			'Optimizer report',
			'mode: ' + mode,
			'level: ' + levelName(level),
			'learned level: ' + levelName(learned),
			'weakness score: ' + weakness,
			'architecture: ' + bits + '-bit',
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

		#if x86_BUILD
		return 32;
		#else
		return 64;
		#end
	}

	static function detectRamMb():Int
	{
		#if (sys && (android || linux))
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
		#end

		return -1;
	}

	static function detectCores():Int
	{
		#if (sys && windows)
		var env:String = Sys.getEnv('NUMBER_OF_PROCESSORS');

		if (env != null)
		{
			var parsed:Null<Int> = Std.parseInt(env);

			if (parsed != null)
				return parsed;
		}
		#end

		#if (sys && (android || linux))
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
		#if (cpp && !SWITCH_BUILD)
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
			if (ramMb <= 1536) score += 3;
			else if (ramMb <= 2560) score += 2;
			else if (ramMb <= 4096) score += 1;
		}

		if (cores > 0)
		{
			if (cores <= 2) score += 2;
			else if (cores <= 4) score += 1;
		}

		score += gpuScore;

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
		{
			restoreAll();
			applyLevel();
		}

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

	static function applyLevel():Void
	{
		level = resolveLevel();

		if (level >= BALANCED)
		{
			var mobile:Bool = PlatformUtil.isMobile;

			if (mobile || level >= PERFORMANCE)
				forceMaxInt('framerate', 60);

			if (!mobile && bits == 32)
				forceValue('cacheOnGPU', true);

			if (level >= PERFORMANCE)
			{
				forceValue('shaders', false);
				forceValue('lowQuality', true);
				forceValue('comboStacking', false);
				forceMaxFloat('splashAlpha', 0.35);

				if (!mobile)
					forceValue('cacheOnGPU', true);
			}

			if (level >= EXTREME)
			{
				forceValue('antialiasing', false);
				forceMaxFloat('splashAlpha', 0.0);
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

	static function forceMaxInt(field:String, cap:Int):Void
	{
		var current:Dynamic = Reflect.field(ClientPrefs.data, field);

		if (current == null) return;

		var number:Float = current;

		if (number <= cap) return;

		remember(field, current);
		applied.set(field, cap);
		Reflect.setField(ClientPrefs.data, field, cap);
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

	static function applyFramerate():Void
	{
		var target:Int = ClientPrefs.data.framerate;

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

	static function onPreStateSwitch():Void
	{
		thawGc();
	}

	static function onPostStateSwitch():Void
	{
		lastStamp = Timer.stamp();
		stateAge = 0;
		windowTime = 0;
		windowFrames = 0;
		windowDirty = false;
		slowWindows = 0;
		memoryTimer = 0;
		cleanCooldown = 0;
		cleanBackoff = MEMORY_CLEAN_COOLDOWN;

		if (!gpuProbed && gpuTries < GPU_PROBE_MAX_TRIES)
			retryGpuProbe();

		if (level >= BALANCED)
			collect(true, level >= PERFORMANCE || bits == 32);

		refreshGc();
	}

	static function onPostUpdate():Void
	{
		#if (desktop && !OPTIMIZER_NO_HOTKEY)
		if (FlxG.keys.justPressed.F10)
			cycleMode();
		#end

		var now:Float = Timer.stamp();
		var delta:Float = now - lastStamp;
		lastStamp = now;

		if (level <= OFF) return;

		if (delta > 0.5)
			windowDirty = true;

		stateAge += delta;
		windowTime += delta;
		windowFrames++;

		if (windowTime >= WINDOW_SECONDS)
		{
			evaluateWindow();
			windowTime = 0;
			windowFrames = 0;
			windowDirty = false;
		}

		if (cleanCooldown > 0)
			cleanCooldown -= delta;

		memoryTimer += delta;

		if (memoryTimer >= MEMORY_CHECK_SECONDS)
		{
			memoryTimer = 0;
			watchMemory();
		}
	}

	static function evaluateWindow():Void
	{
		if (mode != 'AUTO' || level >= EXTREME || windowDirty || stateAge < WARMUP_SECONDS || Std.isOfType(FlxG.state, LoadingState))
		{
			slowWindows = 0;
			return;
		}

		var fps:Float = windowFrames / windowTime;
		var target:Float = FlxG.drawFramerate;

		if (fps < target * SLOW_RATIO)
			slowWindows++;
		else
			slowWindows = 0;

		if (slowWindows >= SLOW_WINDOWS_TO_ESCALATE)
		{
			slowWindows = 0;
			escalate();
		}
	}

	static function escalate():Void
	{
		var next:Int = level + 1;

		if (next > EXTREME) return;

		learned = next;
		saveStore();
		restoreAll();
		applyLevel();
		writeReport();

		trace('Optimizer: low FPS detected -> ' + describe());
	}

	static function memoryCeiling():Float
	{
		var megabytes:Float;

		if (bits == 32)
			megabytes = PlatformUtil.isMobile ? 340 : 620;
		else
			megabytes = PlatformUtil.isMobile ? 520 : 1400;

		if (ramMb > 0)
			megabytes = Math.min(megabytes, ramMb * 0.28);

		if (level >= EXTREME)
			megabytes *= 0.65;
		else if (level >= PERFORMANCE)
			megabytes *= 0.8;

		return megabytes * MEGABYTE;
	}

	static function gcBudget():Float
	{
		var megabytes:Float = PlatformUtil.isMobile ? 80 : 160;

		if (bits == 32)
			megabytes *= 0.5;

		if (ramMb > 0 && ramMb <= 2048)
			megabytes *= 0.75;

		if (level >= EXTREME)
			megabytes *= 0.7;

		return megabytes * MEGABYTE;
	}

	static function watchMemory():Void
	{
		#if !html5
		var used:Float = System.totalMemory;

		#if cpp
		if (gcFrozen && used > gcBase + gcBudget())
		{
			collect(false, false);
			gcBase = System.totalMemory;
			return;
		}
		#end

		if (cleanCooldown <= 0 && used > memoryCeiling())
		{
			flushMemory();

			var after:Float = System.totalMemory;

			cleanBackoff = after > used * 0.95 ? Math.min(cleanBackoff * 2, MEMORY_CLEAN_MAX_COOLDOWN) : MEMORY_CLEAN_COOLDOWN;
			cleanCooldown = cleanBackoff;
		}
		#end
	}

	static function collect(major:Bool, compact:Bool):Void
	{
		#if cpp
		Gc.enable(true);
		Gc.run(major);

		if (compact)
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
		if (level >= PERFORMANCE && Std.isOfType(FlxG.state, PlayState))
			freezeGc();
		else
			thawGc();
		#end
	}

	static function freezeGc():Void
	{
		#if cpp
		if (gcFrozen) return;

		collect(true, false);
		gcBase = System.totalMemory;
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
