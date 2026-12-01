package debug;

import flixel.FlxG;
import haxe.Timer;
import openfl.Lib;
import openfl.events.Event;

enum abstract QualityLevel(Int) from Int to Int
{
	var HIGH = 0;
	var MEDIUM = 1;
	var LOW = 2;

	@:op(A < B) static inline function lt(a:QualityLevel, b:QualityLevel):Bool
		return (a : Int) < (b : Int);

	@:op(A <= B) static inline function lte(a:QualityLevel, b:QualityLevel):Bool
		return (a : Int) <= (b : Int);

	@:op(A > B) static inline function gt(a:QualityLevel, b:QualityLevel):Bool
		return (a : Int) > (b : Int);

	@:op(A >= B) static inline function gte(a:QualityLevel, b:QualityLevel):Bool
		return (a : Int) >= (b : Int);

	public function label():String
	{
		return switch (this)
		{
			case 1: 'MEDIUM';
			case 2: 'LOW';
			default: 'HIGH';
		}
	}
}

class PerformanceGovernor
{
	public static var level(default, null):QualityLevel = QualityLevel.HIGH;
	public static var running(default, null):Bool = false;
	public static var lastReason(default, null):String = 'start';

	public static var onChange:Array<QualityLevel->QualityLevel->String->Void> = [];

	public static var degradeAfter:Float = 5;
	public static var recoverAfter:Float = 25;

	public static var degradeRatio:Float = 1.25;

	public static var recoverRatio:Float = 1.06;

	public static var applyToPrefs:Bool = false;

	public static var smoothedMs(default, null):Float = 0;

	static var lastStamp:Float = 0;
	static var ignoreUntil:Float = 0;
	static var slowSeconds:Float = 0;
	static var goodSeconds:Float = 0;
	static var recoverWait:Float = 0;
	static var lastRecoverAt:Float = -1000;
	static var tickAccumulator:Float = 0;
	static var thermalCap:QualityLevel = QualityLevel.HIGH;
	static var prefsBackup:Null<Bool> = null;

	public static function start():Void
	{
		if (running)
			return;

		running = true;
		recoverWait = recoverAfter;
		lastStamp = Timer.stamp();
		ignoreUntil = lastStamp + 3;
		smoothedMs = 0;
		slowSeconds = 0;
		goodSeconds = 0;

		final stage = Lib.current.stage;

		if (stage != null)
		{
			stage.addEventListener(Event.ENTER_FRAME, onFrame);
			stage.addEventListener(Event.ACTIVATE, onActivate);
		}

		if (FlxG.signals != null)
			FlxG.signals.postStateSwitch.add(onStateSwitched);
	}

	public static function stop():Void
	{
		if (!running)
			return;

		running = false;

		final stage = Lib.current.stage;

		if (stage != null)
		{
			stage.removeEventListener(Event.ENTER_FRAME, onFrame);
			stage.removeEventListener(Event.ACTIVATE, onActivate);
		}

		if (FlxG.signals != null)
			FlxG.signals.postStateSwitch.remove(onStateSwitched);

		restorePrefs();
	}

	public static function force(newLevel:QualityLevel, reason:String = 'manual'):Void
	{
		change(newLevel, reason);
		slowSeconds = 0;
		goodSeconds = 0;
	}

	public static inline function isLow():Bool
	{
		return level == QualityLevel.LOW;
	}

	static function onActivate(_:Event):Void
	{
		ignoreUntil = Timer.stamp() + 2;
		lastStamp = Timer.stamp();
	}

	static function onStateSwitched():Void
	{
		ignoreUntil = Timer.stamp() + 3;
		slowSeconds = 0;
		goodSeconds = 0;
	}

	static function onFrame(_:Event):Void
	{
		final now:Float = Timer.stamp();
		final dt:Float = now - lastStamp;
		lastStamp = now;

		if (dt <= 0 || dt > 0.25 || now < ignoreUntil)
			return;

		final ms:Float = dt * 1000;

		final alpha:Float = 1 - Math.exp(-dt / 1.0);
		smoothedMs = smoothedMs <= 0 ? ms : smoothedMs + (ms - smoothedMs) * alpha;

		tickAccumulator += dt;

		if (tickAccumulator < 0.5)
			return;

		final elapsed:Float = tickAccumulator;
		tickAccumulator = 0;

		evaluate(elapsed, now);
	}

	static function evaluate(elapsed:Float, now:Float):Void
	{
		DeviceMonitor.update();
		updateThermalCap();

		if (level < thermalCap)
		{
			change(thermalCap, 'thermal ' + DeviceMonitor.thermal.label());
			return;
		}

		if (DeviceMonitor.lowMemory)
		{
			MemoryMonitor.collect(false);

			if (level < QualityLevel.MEDIUM)
			{
				change(QualityLevel.MEDIUM, 'low memory');
				return;
			}
		}

		final target:Float = FlxG.drawFramerate > 0 ? 1000 / FlxG.drawFramerate : 16.667;

		if (smoothedMs > target * degradeRatio)
		{
			slowSeconds += elapsed;
			goodSeconds = 0;
		}
		else if (smoothedMs < target * recoverRatio)
		{
			goodSeconds += elapsed;
			slowSeconds = 0;
		}
		else
		{
			slowSeconds = Math.max(0, slowSeconds - elapsed);
			goodSeconds = Math.max(0, goodSeconds - elapsed);
		}

		if (slowSeconds >= degradeAfter && level < QualityLevel.LOW)
		{
			if (now - lastRecoverAt < 60)
				recoverWait = Math.min(recoverAfter * 4, recoverWait * 2);

			final lower:QualityLevel = level + 1;
			change(lower, 'low fps (' + Math.round(1000 / smoothedMs) + ')');
			slowSeconds = 0;
		}
		else if (goodSeconds >= recoverWait && level > QualityLevel.HIGH && level > thermalCap)
		{
			lastRecoverAt = now;
			final higher:QualityLevel = level - 1;
			change(higher, 'stable fps');
			goodSeconds = 0;
		}
	}

	static function updateThermalCap():Void
	{
		final thermal:ThermalState = DeviceMonitor.thermal;

		if (thermal >= ThermalState.SEVERE)
			thermalCap = QualityLevel.LOW;
		else if (thermal == ThermalState.MODERATE)
			thermalCap = QualityLevel.MEDIUM;
		else
			thermalCap = QualityLevel.HIGH;
	}

	static function change(newLevel:QualityLevel, reason:String):Void
	{
		if (newLevel == level)
			return;

		final old:QualityLevel = level;

		level = newLevel;
		lastReason = reason;

		DebugLog.info('Quality ' + old.label() + ' -> ' + newLevel.label() + ' (' + reason + ')', 'Governor');

		applyPrefs();

		for (listener in onChange.copy())
		{
			try
			{
				listener(old, newLevel, reason);
			}
			catch (e:Dynamic)
			{
				DebugLog.error('Governor listener failed: ' + e, 'Governor');
			}
		}
	}

	static function applyPrefs():Void
	{
		if (!applyToPrefs)
			return;

		if (level == QualityLevel.LOW)
		{
			if (prefsBackup == null)
				prefsBackup = ClientPrefs.data.lowQuality;

			ClientPrefs.data.lowQuality = true;
		}
		else
		{
			restorePrefs();
		}
	}

	static function restorePrefs():Void
	{
		if (prefsBackup != null)
		{
			ClientPrefs.data.lowQuality = prefsBackup;
			prefsBackup = null;
		}
	}
}
