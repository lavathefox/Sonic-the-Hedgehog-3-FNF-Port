package debug;

import haxe.Timer;
import lime.system.System as LimeSystem;

#if android
import lime.system.JNI;
#end

#if (ios && cpp)
@:cppInclude('objc/runtime.h')
@:cppInclude('objc/message.h')
@:cppInclude('dlfcn.h')
@:cppFileCode('
static double debug_ios_stat(int which)
{
	Class deviceClass = objc_getClass("UIDevice");
	Class infoClass = objc_getClass("NSProcessInfo");

	if (infoClass == 0)
		return -1;

	id info = ((id(*)(id, SEL))objc_msgSend)((id)infoClass, sel_registerName("processInfo"));

	switch (which)
	{
		case 0:
		case 1:
		{
			if (deviceClass == 0)
				return -1;

			id device = ((id(*)(id, SEL))objc_msgSend)((id)deviceClass, sel_registerName("currentDevice"));
			((void(*)(id, SEL, BOOL))objc_msgSend)(device, sel_registerName("setBatteryMonitoringEnabled:"), YES);

			if (which == 1)
				return (double)((long(*)(id, SEL))objc_msgSend)(device, sel_registerName("batteryState"));

			#if defined(__arm64__) || defined(__aarch64__)
			return (double)((float(*)(id, SEL))objc_msgSend)(device, sel_registerName("batteryLevel"));
			#else
			return -1;
			#endif
		}
		case 2:
			return (double)((long(*)(id, SEL))objc_msgSend)(info, sel_registerName("thermalState"));
		case 3:
			return ((BOOL(*)(id, SEL))objc_msgSend)(info, sel_registerName("isLowPowerModeEnabled")) ? 1 : 0;
		case 4:
		{
			typedef size_t (*available_fn)(void);
			available_fn fn = (available_fn)dlsym(RTLD_DEFAULT, "os_proc_available_memory");
			return fn ? (double)fn() : -1;
		}
		case 5:
			return (double)((unsigned long long(*)(id, SEL))objc_msgSend)(info, sel_registerName("physicalMemory"));
		case 6:
			return (double)((unsigned long(*)(id, SEL))objc_msgSend)(info, sel_registerName("activeProcessorCount"));
	}

	return -1;
}
')
#end
class DeviceMonitor
{
	public static var interval:Float = 2;

	public static var batteryPercent(default, null):Int = -1;
	public static var charging(default, null):Bool = false;
	public static var batteryTempC(default, null):Float = Math.NaN;
	public static var powerSaver(default, null):Bool = false;

	public static var thermal(default, null):ThermalState = ThermalState.UNKNOWN;

	public static var thermalHeadroom(default, null):Float = Math.NaN;

	public static var ramAvailableBytes(default, null):Float = -1;
	public static var ramTotalBytes(default, null):Float = -1;
	public static var lowMemory(default, null):Bool = false;
	public static var nativeHeapBytes(default, null):Float = -1;

	public static var refreshRate(default, null):Float = 0;
	public static var cpuCores(default, null):Int = 0;

	static var nextRead:Float = 0;

	#if android
	static inline var HELPER:String = 'me/funkin/sonic3/PerformanceHelper';

	static var statsMethod:Dynamic = null;
	static var sustainedMethod:Dynamic = null;
	static var broken:Bool = false;
	#end

	public static var supported(get, never):Bool;

	public static function update(force:Bool = false):Void
	{
		final now:Float = Timer.stamp();

		if (!force && now < nextRead)
			return;

		nextRead = now + interval;

		#if android
		readAndroid();
		#elseif (ios && cpp)
		readIOS();
		#end

		if (refreshRate <= 0)
			refreshRate = readLimeRefreshRate();
	}

	public static function setSustainedPerformance(enabled:Bool):Void
	{
		#if android
		if (broken)
			return;

		try
		{
			if (sustainedMethod == null)
				sustainedMethod = JNI.createStaticMethod(HELPER, 'setSustainedPerformance', '(Z)V');

			sustainedMethod(enabled);
		}
		catch (e:Dynamic)
		{
			DebugLog.warn('setSustainedPerformance failed: ' + e, 'Device');
		}
		#end
	}

	public static function deviceLine():String
	{
		final parts:Array<String> = [];

		final vendor:String = safeString(LimeSystem.deviceVendor);
		final model:String = safeString(LimeSystem.deviceModel);
		final name:String = StringTools.trim(vendor + ' ' + model);

		if (name.length > 0)
			parts.push(name);

		final os:String = StringTools.trim(safeString(LimeSystem.platformName) + ' ' + safeString(LimeSystem.platformVersion));

		if (os.length > 0)
			parts.push(os);

		parts.push(architecture());

		if (cpuCores > 0)
			parts.push(cpuCores + ' cores');

		if (refreshRate > 0)
			parts.push(Math.round(refreshRate) + ' Hz');

		return parts.join(' • ');
	}

	public static function batteryLine():Null<String>
	{
		if (batteryPercent < 0)
			return null;

		var line:String = batteryPercent + '%' + (charging ? ' (charging)' : '');

		if (!Math.isNaN(batteryTempC))
			line += ' • ' + MemoryMonitor.round(batteryTempC, 1) + '°C';

		if (powerSaver)
			line += ' • power saver';

		return line;
	}

	public static function thermalLine():Null<String>
	{
		if (thermal == ThermalState.UNKNOWN)
			return null;

		var line:String = thermal.label();

		if (!Math.isNaN(thermalHeadroom))
			line += ' (headroom ' + MemoryMonitor.round(thermalHeadroom, 2) + ')';

		return line;
	}

	public static function ramLine():Null<String>
	{
		if (ramAvailableBytes < 0)
			return null;

		#if ios
		var line:String = MemoryMonitor.formatBytes(ramAvailableBytes) + ' left before the system closes the app';
		#else
		var line:String = MemoryMonitor.formatBytes(ramAvailableBytes) + ' free';

		if (ramTotalBytes > 0)
			line += ' of ' + MemoryMonitor.formatBytes(ramTotalBytes);

		if (lowMemory)
			line += ' • LOW MEMORY';
		#end

		return line;
	}

	public static function architecture():String
	{
		#if cpp
		// Asked to the C++ compiler: one Haxe build produces every Android ABI, so Haxe defines cannot tell them apart.
		var code:Int = 0;
		untyped __cpp__('
#if defined(__aarch64__) || defined(_M_ARM64)
{0} = 1;
#elif defined(__arm__) || defined(_M_ARM)
{0} = 2;
#elif defined(__x86_64__) || defined(_M_X64)
{0} = 3;
#elif defined(__i386__) || defined(_M_IX86)
{0} = 4;
#endif
', code);

		return switch (code)
		{
			case 1: 'arm64';
			case 2: 'armv7';
			case 3: 'x64';
			case 4: 'x86';
			default: 'unknown';
		}
		#elseif html5
		return 'wasm/js';
		#else
		return 'unknown';
		#end
	}

	static function get_supported():Bool
	{
		#if android
		return !broken;
		#elseif (ios && cpp)
		return true;
		#else
		return false;
		#end
	}

	static function readLimeRefreshRate():Float
	{
		try
		{
			final display = LimeSystem.getDisplay(0);

			if (display != null && display.currentMode != null)
				return display.currentMode.refreshRate;
		}
		catch (e:Dynamic) {}

		return 0;
	}

	static inline function safeString(value:Null<String>):String
	{
		return value == null ? '' : value;
	}

	#if android
	static function readAndroid():Void
	{
		if (broken)
			return;

		try
		{
			if (statsMethod == null)
				statsMethod = JNI.createStaticMethod(HELPER, 'getStats', '()Ljava/lang/String;');

			final raw:String = statsMethod();

			if (raw == null || raw.length == 0)
				throw 'empty result (is PerformanceHelper.java in the build?)';

			parseAndroid(raw);
		}
		catch (e:Dynamic)
		{
			broken = true;
			DebugLog.warn('PerformanceHelper unavailable: ' + e, 'Device');
		}
	}

	static function parseAndroid(raw:String):Void
	{
		final f:Array<String> = raw.split(',');

		if (f.length < 12)
			throw 'unexpected stats format: ' + raw;

		batteryPercent = Std.int(num(f[0], -1));
		charging = num(f[1], 0) > 0;

		final temp:Float = num(f[2], -1000);
		batteryTempC = temp <= -999 ? Math.NaN : temp;

		thermal = Std.int(num(f[3], -1));

		final headroom:Float = num(f[4], -1);
		thermalHeadroom = headroom < 0 ? Math.NaN : headroom;

		powerSaver = num(f[5], 0) > 0;
		ramAvailableBytes = num(f[6], -1);
		ramTotalBytes = num(f[7], -1);
		lowMemory = num(f[8], 0) > 0;
		nativeHeapBytes = num(f[9], -1);

		final hz:Float = num(f[10], 0);

		if (hz > 0)
			refreshRate = hz;

		cpuCores = Std.int(num(f[11], 0));
	}

	static function num(text:String, fallback:Float):Float
	{
		final value:Float = Std.parseFloat(text);
		return Math.isNaN(value) ? fallback : value;
	}
	#end

	#if (ios && cpp)
	static inline function stat(which:Int):Float
	{
		return untyped __cpp__('debug_ios_stat({0})', which);
	}

	static function readIOS():Void
	{
		try
		{
			final level:Float = stat(0);
			batteryPercent = level < 0 ? -1 : Math.round(level * 100);

			final state:Int = Std.int(stat(1));
			charging = state == 2 || state == 3;

			thermal = switch (Std.int(stat(2)))
			{
				case 0: ThermalState.NONE;
				case 1: ThermalState.LIGHT;
				case 2: ThermalState.SEVERE;
				case 3: ThermalState.CRITICAL;
				default: ThermalState.UNKNOWN;
			}

			powerSaver = stat(3) > 0;
			ramAvailableBytes = stat(4);
			ramTotalBytes = stat(5);
			cpuCores = Std.int(Math.max(0, stat(6)));
		}
		catch (e:Dynamic) {}
	}
	#end
}
