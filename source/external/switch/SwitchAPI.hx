package external.switch;

import backend.switch.SwitchConfig;
import backend.switch.SwitchLog;
import backend.switch.SwitchRuntime;
import haxe.Json;

class SwitchAPI
{
	public static function isSwitch():Bool
	{
		#if SWITCH_BUILD
		return true;
		#else
		return false;
		#end
	}

	public static function isEmulator():Bool
		return isSwitch() && SwitchRuntime.likelyEmulator;

	public static function isDocked():Bool
		return isSwitch() && SwitchRuntime.isDocked();

	public static function getHorizonVersion():String
		return isSwitch() ? SwitchRuntime.getHorizonVersion() : '';

	public static function getHeapMB():Float
		return isSwitch() ? SwitchRuntime.getHeapMB() : 0;

	public static function getMemoryMB():Float
		return SwitchRuntime.getMemoryMB();

	public static function getDataDir():String
		return isSwitch() ? SwitchRuntime.dataDir : '';

	public static function getLogPath():String
		return SwitchLog.path;

	public static function getLastBreadcrumb():String
		return SwitchLog.lastBreadcrumb;

	public static function breadcrumb(tag:String):Void
		SwitchLog.breadcrumb(tag);

	public static function logInfo(message:String):Void
		SwitchLog.info(message);

	public static function logWarn(message:String):Void
		SwitchLog.warn(message);

	public static function getConfig(key:String, ?fallback:Dynamic):Dynamic
		return SwitchConfig.get(key, fallback);

	public static function getConfigJSON():String
		return SwitchConfig.toJson();

	public static function collectGarbage():Void
		SwitchRuntime.collectGarbage();

	public static function setTargetFps(fps:Int):Bool
		return isSwitch() && SwitchRuntime.setTargetFps(fps);

	public static function getInfoJSON():String
	{
		return Json.stringify({
			runtimeVersion: SwitchRuntime.VERSION,
			isSwitch: isSwitch(),
			emulator: isEmulator(),
			horizon: getHorizonVersion(),
			heapMB: Math.round(getHeapMB()),
			memoryMB: getMemoryMB(),
			sdReady: SwitchRuntime.sdReady,
			dataDir: getDataDir(),
			logPath: getLogPath(),
			lastBreadcrumb: getLastBreadcrumb()
		});
	}
}
