package debug;

import flixel.FlxG;
import haxe.Timer;
import openfl.system.System;

#if cpp
import cpp.vm.Gc;
#end

class MemoryMonitor
{
	public static var heapBytes(default, null):Float = 0;

	public static var reservedBytes(default, null):Float = 0;

	public static var processBytes(default, null):Float = 0;

	public static var peakHeapBytes(default, null):Float = 0;
	public static var peakProcessBytes(default, null):Float = 0;

	public static var textureCount(default, null):Int = 0;

	public static var textureBytes(default, null):Float = 0;

	public static var leakSuspected(default, null):Bool = false;

	public static var processInterval:Float = 2;
	public static var textureInterval:Float = 3;
	public static var leakWindowSeconds:Float = 10;

	public static var leakMinGrowthBytes:Float = 8 * 1024 * 1024;

	public static var scanTextures:Bool = false;

	static var nextProcessRead:Float = 0;
	static var nextTextureScan:Float = 0;

	static var windowStart:Float = -1;
	static var windowMin:Float = Math.POSITIVE_INFINITY;
	static var floors:Array<Float> = [];

	public static function update():Void
	{
		final now:Float = Timer.stamp();

		readHeap();

		if (heapBytes > peakHeapBytes)
			peakHeapBytes = heapBytes;

		if (now >= nextProcessRead)
		{
			nextProcessRead = now + processInterval;
			processBytes = ProcessMemory.resident();

			if (processBytes > peakProcessBytes)
				peakProcessBytes = processBytes;
		}

		if (scanTextures && now >= nextTextureScan)
		{
			nextTextureScan = now + textureInterval;
			scanTextureCache();
		}

		trackLeak(now);
	}

	public static function resetPeaks():Void
	{
		peakHeapBytes = heapBytes;
		peakProcessBytes = processBytes;
	}

	public static function collect(major:Bool = true):Void
	{
		#if cpp
		Gc.run(major);

		if (major)
			Gc.compact();
		#elseif hl
		hl.Gc.major();
		#end

		floors = [];
		windowStart = -1;
		windowMin = Math.POSITIVE_INFINITY;
		leakSuspected = false;

		update();
	}

	public static function formatBytes(bytes:Float, decimals:Int = 1):String
	{
		if (bytes < 0 || Math.isNaN(bytes))
			return 'n/a';

		final units:Array<String> = ['B', 'KB', 'MB', 'GB', 'TB'];
		var value:Float = bytes;
		var unit:Int = 0;

		while (value >= 1024 && unit < units.length - 1)
		{
			value /= 1024;
			unit++;
		}

		return unit == 0 ? Std.int(value) + ' B' : round(value, decimals) + ' ' + units[unit];
	}

	public static inline function round(value:Float, decimals:Int = 1):Float
	{
		final factor:Float = Math.pow(10, decimals);
		return Math.round(value * factor) / factor;
	}

	static function readHeap():Void
	{
		#if cpp
		heapBytes = Gc.memInfo64(Gc.MEM_INFO_USAGE);
		reservedBytes = Gc.memInfo64(Gc.MEM_INFO_RESERVED);
		#else
		heapBytes = System.totalMemory;
		reservedBytes = 0;
		#end
	}

	static function trackLeak(now:Float):Void
	{
		if (windowStart < 0)
			windowStart = now;

		if (heapBytes < windowMin)
			windowMin = heapBytes;

		if (now - windowStart < leakWindowSeconds)
			return;

		floors.push(windowMin);

		if (floors.length > 4)
			floors.shift();

		windowStart = now;
		windowMin = Math.POSITIVE_INFINITY;

		leakSuspected = false;

		if (floors.length == 4)
		{
			var rising:Bool = true;

			for (i in 1...floors.length)
			{
				if (floors[i] < floors[i - 1])
				{
					rising = false;
					break;
				}
			}

			leakSuspected = rising && (floors[3] - floors[0]) >= leakMinGrowthBytes;
		}
	}

	static function scanTextureCache():Void
	{
		var count:Int = 0;
		var bytes:Float = 0;

		try
		{
			@:privateAccess
			for (graphic in FlxG.bitmap._cache)
			{
				if (graphic == null)
					continue;

				count++;

				if (graphic.bitmap != null)
					bytes += graphic.bitmap.width * graphic.bitmap.height * 4;
			}
		}
		catch (e:Dynamic) {}

		textureCount = count;
		textureBytes = bytes;
	}
}
