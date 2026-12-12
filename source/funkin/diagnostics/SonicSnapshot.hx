package diagnostics;

import backend.Optimizer;
import debug.DeviceMonitor;
import debug.FPSCounter;
import debug.MemoryMonitor;
import debug.PerformanceGovernor;
import flixel.FlxG;
import haxe.Timer;
import util.SystemUtil;

class SonicSnapshot
{
	static inline var INTERVAL:Float = 5;

	public static var stamp(default, null):Float = 0;

	static var text:String = 'No snapshot captured yet';
	static var elapsed:Float = 0;
	static var hooked:Bool = false;

	public static function init():Void
	{
		if (hooked) return;
		hooked = true;

		capture();
		FlxG.signals.postUpdate.add(tick);
		FlxG.signals.postStateSwitch.add(capture);
	}

	public static function latest():String
	{
		return text;
	}

	public static function age():Float
	{
		return stamp > 0 ? Timer.stamp() - stamp : -1;
	}

	public static function capture():Void
	{
		text = SonicReport.safe(compose);
		stamp = Timer.stamp();
		elapsed = 0;
	}

	static function tick():Void
	{
		elapsed += FlxG.elapsed;

		if (elapsed >= INTERVAL)
			capture();
	}

	static function compose():String
	{
		var out:StringBuf = new StringBuf();

		out.add('State: ' + Breadcrumbs.lastState + '\n');
		out.add('Uptime: ' + Math.round(SystemUtil.getUptime()) + ' s\n');
		out.add(SonicReport.safe(Optimizer.describe) + '\n');
		out.add('Device: ' + SonicReport.safe(DeviceMonitor.deviceLine) + '\n');

		var battery:Null<String> = DeviceMonitor.batteryLine();
		var thermal:Null<String> = DeviceMonitor.thermalLine();
		var ram:Null<String> = DeviceMonitor.ramLine();

		if (battery != null)
			out.add('Battery: ' + battery + '\n');

		if (thermal != null)
			out.add('Thermal: ' + thermal + '\n');

		if (ram != null)
			out.add('RAM: ' + ram + '\n');

		MemoryMonitor.update();
		out.add('Haxe heap: ' + MemoryMonitor.formatBytes(MemoryMonitor.heapBytes) + ' (peak ' + MemoryMonitor.formatBytes(MemoryMonitor.peakHeapBytes) + ')\n');

		if (MemoryMonitor.processBytes > 0)
			out.add('Process: ' + MemoryMonitor.formatBytes(MemoryMonitor.processBytes) + '\n');

		if (MemoryMonitor.textureCount > 0)
			out.add('Textures: ' + MemoryMonitor.textureCount + ' (~' + MemoryMonitor.formatBytes(MemoryMonitor.textureBytes) + ')\n');

		out.add('Leak suspected: ' + (MemoryMonitor.leakSuspected ? 'YES' : 'no') + '\n');

		var counter:Null<FPSCounter> = FPSCounter.instance;

		if (counter != null)
			out.add(counter.statsSummary() + '\n');

		out.add('Quality: ' + PerformanceGovernor.level.label() + ' (' + PerformanceGovernor.lastReason + ')');
		return out.toString();
	}
}
